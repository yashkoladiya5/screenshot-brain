import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Seam over the platform connectivity plugin so the scan policy is testable
/// without any native channel.
abstract interface class ConnectivityService {
  /// True when the active connection is Wi-Fi (or wired ethernet, which
  /// behaves like Wi-Fi for the "big download" policy this setting models).
  Future<bool> isOnWifi();

  /// True when any usable connection exists (Wi-Fi, ethernet or mobile).
  Future<bool> isOnline();

  /// Emits the Wi-Fi state whenever the platform reports a connectivity
  /// change, so the scan policy can react without polling.
  Stream<bool> watchWifi();

  /// Emits whether any usable connection exists, starting with the current
  /// state. Lets banners distinguish "offline" from "on mobile data".
  Stream<bool> watchOnline();
}

/// `connectivity_plus`-backed [ConnectivityService].
///
/// Every platform call is guarded: a missing plugin channel or a vendor bug
/// degrades to `false` (unknown) rather than crashing the scan policy, and
/// the watch streams emit the current state first so subscribers never wait
/// for a change that may not come.
class PlatformConnectivityService implements ConnectivityService {
  PlatformConnectivityService([Connectivity? connectivity])
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Future<bool> isOnWifi() async {
    try {
      return _isWifi(await _connectivity.checkConnectivity());
    } catch (error, stack) {
      // A missing platform channel or a vendor bug must degrade to "unknown"
      // (false), not crash the scan policy that calls this.
      debugPrint('[Connectivity] check failed: $error\n$stack');
      return false;
    }
  }

  @override
  Future<bool> isOnline() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return results.any((r) => r != ConnectivityResult.none);
    } catch (error, stack) {
      debugPrint('[Connectivity] check failed: $error\n$stack');
      return false;
    }
  }

  @override
  Stream<bool> watchWifi() async* {
    // Emit the current state first. `onConnectivityChanged` only fires on a
    // change, so a screen that subscribes while already on Wi-Fi used to sit
    // on "Checking connection…" until the network switched.
    yield await isOnWifi();
    yield* _connectivity.onConnectivityChanged.map(_isWifi).handleError((
      Object error,
      StackTrace stack,
    ) {
      debugPrint('[Connectivity] watch failed: $error\n$stack');
    }).distinct();
  }

  @override
  Stream<bool> watchOnline() async* {
    yield await isOnline();
    yield* _connectivity.onConnectivityChanged
        .map((results) => results.any((r) => r != ConnectivityResult.none))
        .handleError((Object error, StackTrace stack) {
          debugPrint('[Connectivity] online watch failed: $error\n$stack');
        })
        .distinct();
  }

  static bool _isWifi(List<ConnectivityResult> results) =>
      results.contains(ConnectivityResult.wifi) ||
      results.contains(ConnectivityResult.ethernet);
}

final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  return PlatformConnectivityService();
});

/// Live Wi-Fi state for banners and status chips.
final wifiStateProvider = StreamProvider<bool>(
  (ref) => ref.watch(connectivityServiceProvider).watchWifi(),
);

/// Live online state for banners. Null while the first check is in flight.
final onlineStateProvider = StreamProvider<bool>(
  (ref) => ref.watch(connectivityServiceProvider).watchOnline(),
);

/// Pure gate for the "OCR on Wi-Fi only" setting.
///
/// Unknown connectivity must never block OCR: an unreadable platform state
/// should behave like the default (off) rather than silently pausing every
/// scan forever.
bool shouldDeferOcr({required bool wifiOnly, required bool? onWifi}) {
  if (!wifiOnly) return false;
  if (onWifi == null) return false;
  return !onWifi;
}

/// Human-readable label for the current connection, used by the settings
/// screen and the scan banner. [onWifi] is null while the state is unknown.
String connectivityLabel({required bool? onWifi, required bool online}) {
  if (!online) return 'Offline';
  if (onWifi == null) return 'Checking connection…';
  return onWifi ? 'Wi-Fi' : 'Mobile data';
}

/// True when an OCR batch may run given the current connection and the
/// "Wi-Fi only" preference. Unknown connection state is treated as allowed
/// so a flaky connectivity plugin does not silently block processing; the
/// scan itself still fails gracefully if the network is truly gone.
bool canProcessOcr({
  required bool ocrOnWifiOnly,
  required bool? onWifi,
  required bool online,
}) {
  if (!online) return false;
  // Delegate to the single deferral rule so this gate and [shouldDeferOcr]
  // can never disagree about unknown connectivity.
  return !shouldDeferOcr(wifiOnly: ocrOnWifiOnly, onWifi: onWifi);
}

/// True when the device is on a metered connection that "Wi-Fi only" should
/// defer, i.e. online, definitely not on Wi-Fi. Null state never defers.
bool isMeteredConnection({required bool? onWifi, required bool online}) {
  if (!online) return false;
  return onWifi == false;
}

/// An icon suggestion for [connectivityLabel]'s state, for banners. Delegates
/// to [connectionSeverity] so the icon and the banner tone can never disagree.
String connectivityIconName({required bool? onWifi, required bool online}) =>
    connectionSeverity(onWifi: onWifi, online: online).iconName;

/// Severity of the current connection, for banner colour selection.
enum ConnectionSeverity { unknown, offline, metered, unmetered }

/// Classifies a connection state so banners can pick one of four tones.
ConnectionSeverity connectionSeverity({
  required bool? onWifi,
  required bool online,
}) {
  if (!online) return ConnectionSeverity.offline;
  if (onWifi == null) return ConnectionSeverity.unknown;
  return onWifi ? ConnectionSeverity.unmetered : ConnectionSeverity.metered;
}

/// True when the connection state may hold a scan back, so the settings
/// screen can warn before the user starts one.
bool connectionBlocksWifiOnlyScan({
  required bool ocrOnWifiOnly,
  required bool? onWifi,
  required bool online,
}) {
  if (!ocrOnWifiOnly) return false;
  return !online || shouldDeferOcr(wifiOnly: true, onWifi: onWifi);
}

/// Icon-name pairs for the connection banner, kept as data so widgets can map
/// them to their own icon sets.
extension ConnectionSeverityPresentation on ConnectionSeverity {
  /// A short label for status chips.
  String get chipLabel => switch (this) {
    ConnectionSeverity.unknown => 'Checking…',
    ConnectionSeverity.offline => 'Offline',
    ConnectionSeverity.metered => 'Mobile data',
    ConnectionSeverity.unmetered => 'Wi-Fi',
  };

  /// True when scanning that respects "Wi-Fi only" should be paused.
  bool get pausesWifiOnlyScan =>
      this == ConnectionSeverity.offline || this == ConnectionSeverity.metered;

  /// Icon name for the same state, kept next to [chipLabel] so a banner picks
  /// label and icon from one switch instead of two parallel ones that could
  /// drift (e.g. "Mobile data" paired with the wifi glyph).
  String get iconName => switch (this) {
    ConnectionSeverity.unknown => 'sync',
    ConnectionSeverity.offline => 'wifi_off',
    ConnectionSeverity.metered => 'signal_cellular_alt',
    ConnectionSeverity.unmetered => 'wifi',
  };
}
