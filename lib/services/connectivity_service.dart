import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Seam over the platform connectivity plugin so the scan policy is testable
/// without any native channel.
abstract interface class ConnectivityService {
  /// True when the active connection is Wi-Fi (or wired ethernet, which
  /// behaves like Wi-Fi for the "big download" policy this setting models).
  Future<bool> isOnWifi();
}

class PlatformConnectivityService implements ConnectivityService {
  PlatformConnectivityService([Connectivity? connectivity])
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Future<bool> isOnWifi() async {
    final results = await _connectivity.checkConnectivity();
    return results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.ethernet);
  }
}

final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  return PlatformConnectivityService();
});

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
