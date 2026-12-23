import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

/// Coarse-grained, app-level view of gallery (photo) access.
///
/// This is the state-machine state for the gallery permission, replacing the
/// earlier "bool soup": every platform nuance (iOS limited/partial access,
/// permanently denied, OS restrictions) maps onto exactly one state.
enum GalleryPermissionStatus {
  /// Full read access to the photo library.
  granted,

  /// Partial access (iOS "Selected Photos" / Android limited media).
  /// The app can read the visible subset only.
  limited,

  /// Denied, but a fresh request will show the system dialog again.
  denied,

  /// Denied and the system will no longer show a dialog; the user must go
  /// through system settings.
  permanentlyDenied,

  /// Denied by an OS-level policy the user cannot change (e.g. parental
  /// controls on iOS). Requesting again is pointless and settings won't help.
  restricted,

  /// The current platform/OS version does not support this permission axis.
  unsupported,
}

/// Immutable result of a gallery-permission check or request.
class GalleryPermissionResult {
  const GalleryPermissionResult(this.status);

  final GalleryPermissionStatus status;

  /// Whether the app can read (at least part of) the photo library now.
  bool get canReadPhotos =>
      status == GalleryPermissionStatus.granted ||
      status == GalleryPermissionStatus.limited;

  /// Whether showing the system-settings prompt is the right next step.
  bool get shouldOpenSettings =>
      status == GalleryPermissionStatus.permanentlyDenied;

  /// Short label for chips/badges in the permission screen.
  String get label {
    switch (status) {
      case GalleryPermissionStatus.granted:
        return 'Granted';
      case GalleryPermissionStatus.limited:
        return 'Limited access';
      case GalleryPermissionStatus.denied:
        return 'Not granted';
      case GalleryPermissionStatus.permanentlyDenied:
        return 'Blocked';
      case GalleryPermissionStatus.restricted:
        return 'Restricted';
      case GalleryPermissionStatus.unsupported:
        return 'Unsupported';
    }
  }

  /// True when the user must leave the app to change the outcome.
  bool get requiresSettings => shouldOpenSettings;

  /// Whether asking the system for permission again would surface a dialog.
  /// False for permanent denial/restriction — this is what prevents the
  /// double-prompt loop.
  bool get canRetryRequest =>
      status == GalleryPermissionStatus.denied ||
      status == GalleryPermissionStatus.unsupported;

  /// True when nothing blocks reading screenshots right now (granted,
  /// limited or unsupported platforms such as desktop where the file system
  /// is read directly).
  bool get canProceed =>
      canReadPhotos || status == GalleryPermissionStatus.unsupported;

  /// A short call to action that matches the status: the primary button
  /// label on the permission screen.
  String get primaryActionLabel {
    if (canReadPhotos) return 'Continue';
    if (requiresSettings) return 'Open Settings';
    if (status == GalleryPermissionStatus.restricted) return 'Learn more';
    if (status == GalleryPermissionStatus.unsupported) return 'Continue';
    return 'Allow Access';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GalleryPermissionResult && other.status == status;

  @override
  int get hashCode => status.hashCode;

  @override
  String toString() => 'GalleryPermissionResult(${status.name})';
}

class PermissionService {
  static final _log = <String>[];
  static const int _maxLogEntries = 200;

  /// Gallery permissions only exist on Android and iOS. Desktop and web read
  /// files directly, and touching `Platform` there throws; every entry point
  /// short-circuits to [GalleryPermissionStatus.unsupported] instead.
  static bool get _isGalleryPlatform =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  static void _debug(String msg) {
    debugPrint('[PermissionService] $msg');
    _log.add(msg);
    // Bound memory: drop oldest entries beyond the cap.
    if (_log.length > _maxLogEntries) {
      _log.removeRange(0, _log.length - _maxLogEntries);
    }
  }

  static List<String> get logs => List.unmodifiable(_log);

  /// Pure mapping from a permission_handler status (plus platform context)
  /// onto the app-level state machine. No plugin calls — unit-testable.
  static GalleryPermissionStatus statusFrom({
    required PermissionStatus permissionStatus,
    required bool isIos,
  }) {
    switch (permissionStatus) {
      case PermissionStatus.granted:
      // Provisional notifications-style access still allows reading.
      case PermissionStatus.provisional:
        return GalleryPermissionStatus.granted;
      case PermissionStatus.limited:
        return GalleryPermissionStatus.limited;
      case PermissionStatus.denied:
        return GalleryPermissionStatus.denied;
      case PermissionStatus.permanentlyDenied:
        // On iOS a plain "denied" is permanent until the user revisits
        // Settings; permission_handler already reports it as
        // permanentlyDenied, so no platform split is needed here.
        return GalleryPermissionStatus.permanentlyDenied;
      case PermissionStatus.restricted:
        return isIos
            ? GalleryPermissionStatus.restricted
            : GalleryPermissionStatus.denied;
    }
  }

  /// Pure tie-break for Android when BOTH permission axes are blocked.
  ///
  /// If either axis is permanently denied the combined state must be
  /// `permanentlyDenied`: reporting a retryable `denied` (which the raw
  /// photos status alone would suggest on API < 33, where photos is stuck
  /// at `denied` while storage was denied forever) makes the app re-fire a
  /// request that can never surface a dialog — the exact double-prompt loop
  /// the state machine promises to prevent. Otherwise the photos state is
  /// kept: it is the axis the user sees and the request path targets first.
  static GalleryPermissionStatus resolveBlockedGalleryStatus(
    GalleryPermissionStatus photos,
    GalleryPermissionStatus storage,
  ) {
    if (photos == GalleryPermissionStatus.permanentlyDenied ||
        storage == GalleryPermissionStatus.permanentlyDenied) {
      return GalleryPermissionStatus.permanentlyDenied;
    }
    return photos;
  }

  /// Checks the current gallery access WITHOUT triggering a system dialog.
  static Future<GalleryPermissionResult> checkGalleryPermission() async {
    _debug('checkGalleryPermission() called');
    if (!_isGalleryPlatform) {
      _debug('gallery permissions are not supported on this platform');
      return const GalleryPermissionResult(GalleryPermissionStatus.unsupported);
    }
    final status = await _currentStatus();
    _debug('current gallery status: ${status.name}');
    return GalleryPermissionResult(status);
  }

  /// Requests gallery access following the state machine:
  ///
  /// 1. Read the current status first — if access already exists, or the
  ///    system will not show a dialog again (permanent denial / restriction),
  ///    return immediately. This is the double-prompt guard.
  /// 2. Otherwise fire exactly one request.
  /// 3. On Android, if `Permission.photos` is not the right axis for this OS
  ///    version (denied on API < 33 maps awkwardly), fall back once to
  ///    `Permission.storage`.
  static Future<GalleryPermissionResult>
  requestGalleryPermissionDetailed() async {
    _debug('requestGalleryPermissionDetailed() called');
    if (!_isGalleryPlatform) {
      _debug('request skipped: gallery permissions are unsupported here');
      return const GalleryPermissionResult(GalleryPermissionStatus.unsupported);
    }
    _debug('Platform: ${Platform.operatingSystem}');

    final current = await _currentStatus();
    final currentResult = GalleryPermissionResult(current);
    if (currentResult.canReadPhotos || !currentResult.canRetryRequest) {
      _debug('no request fired (state ${current.name} needs no/ no dialog)');
      return currentResult;
    }

    _debug('requesting Permission.photos');
    // A vendor ROM or a broken plugin channel can make the request itself
    // throw; that must degrade to the last known status instead of surfacing
    // as an unhandled error on the permission screen's button.
    late final PermissionStatus requested;
    try {
      requested = await Permission.photos.request();
    } catch (error, stack) {
      _debug('photos request threw: $error');
      debugPrint('[PermissionService] request stack: $stack');
      return currentResult;
    }
    var status = statusFrom(permissionStatus: requested, isIos: Platform.isIOS);
    _debug('photos request result: ${requested.name} -> ${status.name}');

    // Android fallback: on API < 33 Permission.photos may never grant;
    // legacy storage is the equivalent axis. Request it exactly once.
    if (!Platform.isIOS &&
        (status == GalleryPermissionStatus.denied ||
            status == GalleryPermissionStatus.unsupported)) {
      _debug('photos did not grant on Android, trying storage fallback');
      try {
        final storage = await Permission.storage.request();
        final storageStatus = statusFrom(
          permissionStatus: storage,
          isIos: false,
        );
        if (GalleryPermissionResult(storageStatus).canReadPhotos) {
          return GalleryPermissionResult(storageStatus);
        }
        // Keep the more actionable of the two states (same tie-break the
        // check path uses when both axes end up blocked).
        status = resolveBlockedGalleryStatus(status, storageStatus);
      } catch (error, stack) {
        _debug('storage fallback threw: $error');
        debugPrint('[PermissionService] storage fallback stack: $stack');
      }
    }

    return GalleryPermissionResult(status);
  }

  /// Legacy boolean API kept for existing callers (permission screen).
  static Future<bool> requestGalleryPermission() async {
    _debug('requestGalleryPermission() called');
    final result = await requestGalleryPermissionDetailed();
    return result.canReadPhotos;
  }

  /// Legacy boolean API kept for existing callers (splash, permission screen).
  static Future<bool> hasGalleryPermission() async {
    _debug('hasGalleryPermission() called');
    final result = await checkGalleryPermission();
    _debug('hasGalleryPermission => ${result.canReadPhotos}');
    return result.canReadPhotos;
  }

  /// Plain-language explanation of why the app asks for this permission,
  /// tailored to the current state. Consumed by the permission UI (W7).
  static String purposeExplanationFor(GalleryPermissionStatus status) {
    const purpose =
        'Screenshot Brain reads your screenshots so it can find payment '
        'receipts, tickets and other expense proofs, extract the text with '
        'OCR and let you search them later. Your photos are never uploaded.';

    switch (status) {
      case GalleryPermissionStatus.granted:
        return '$purpose Access is fully granted.';
      case GalleryPermissionStatus.limited:
        return '$purpose You granted access to a partial selection — '
            'screenshots outside that selection cannot be scanned. Open '
            'system settings and choose "Select app access to all photos" '
            'to scan everything.';
      case GalleryPermissionStatus.denied:
        return '$purpose Access was denied; you will be asked again.';
      case GalleryPermissionStatus.permanentlyDenied:
        return '$purpose Access was denied permanently, so the system will '
            'not show the dialog again. You must enable photo access in '
            'system settings.';
      case GalleryPermissionStatus.restricted:
        return '$purpose Access is restricted by a system policy (for '
            'example screen time or parental controls) and cannot be '
            'changed from within the app.';
      case GalleryPermissionStatus.unsupported:
        return '$purpose This device does not support the requested '
            'permission axis.';
    }
  }

  static Future<GalleryPermissionStatus> _currentStatus() async {
    if (!_isGalleryPlatform) return GalleryPermissionStatus.unsupported;
    try {
      final photos = await Permission.photos.status;
      var status = statusFrom(
        permissionStatus: photos,
        isIos: Platform.isIOS,
      );
      if (status == GalleryPermissionStatus.granted ||
          status == GalleryPermissionStatus.limited) {
        return status;
      }
      if (Platform.isIOS) return status;

      // Android: photos may report denied on API < 33 while legacy storage is
      // granted.
      final storage = await Permission.storage.status;
      final storageStatus = statusFrom(
        permissionStatus: storage,
        isIos: false,
      );
      if (GalleryPermissionResult(storageStatus).canReadPhotos) {
        return storageStatus;
      }
      // Both blocked: a permanently-denied storage axis must override the
      // stuck-at-denied photos axis, or the check reports a retryable state
      // forever (same promotion the request path applies).
      return resolveBlockedGalleryStatus(status, storageStatus);
    } catch (error, stack) {
      // A plugin failure during the status read must degrade to "unsupported"
      // (the app's no-permission-needed path on desktop) rather than throw
      // out of checkGalleryPermission and block the splash screen.
      _debug('status read threw: $error');
      debugPrint('[PermissionService] status stack: $stack');
      return GalleryPermissionStatus.unsupported;
    }
  }

  /// One-line next step for the permission screen's primary button, or null
  /// when no action is needed (access already granted).
  static String? nextStepLabelFor(GalleryPermissionStatus status) {
    switch (status) {
      case GalleryPermissionStatus.granted:
        return null;
      case GalleryPermissionStatus.limited:
        return 'Allow all photos';
      case GalleryPermissionStatus.denied:
        return 'Allow access';
      case GalleryPermissionStatus.permanentlyDenied:
        return 'Open settings';
      case GalleryPermissionStatus.restricted:
        return 'Learn more';
      case GalleryPermissionStatus.unsupported:
        return 'Continue without photos';
    }
  }

  static Future<bool> openSettings() async {
    _debug('openSettings() called');
    if (!_isGalleryPlatform) {
      _debug('openSettings() skipped: no gallery permission on this platform');
      return false;
    }
    try {
      final opened = await openAppSettings();
      _debug('openAppSettings() returned: $opened');
      return opened;
    } catch (error, stack) {
      // A vendor ROM without a settings activity throws here; the screen
      // should show its "could not open settings" state, not crash.
      _debug('openAppSettings() failed: $error');
      debugPrint('[PermissionService] openSettings stack: $stack');
      return false;
    }
  }
}

/// Stable codes for logging and analytics, decoupled from the enum names so a
/// rename does not invalidate stored telemetry.
extension GalleryPermissionStatusCodes on GalleryPermissionStatus {
  String get analyticsCode => switch (this) {
    GalleryPermissionStatus.granted => 'granted',
    GalleryPermissionStatus.limited => 'limited',
    GalleryPermissionStatus.denied => 'denied',
    GalleryPermissionStatus.permanentlyDenied => 'permanently_denied',
    GalleryPermissionStatus.restricted => 'restricted',
    GalleryPermissionStatus.unsupported => 'unsupported',
  };
}

/// Badge presentation for the permission status, used by the settings row.
extension PermissionStatusBadge on GalleryPermissionStatus {
  /// True when the status should be rendered in the error/success tone.
  bool get isBlocking =>
      this == GalleryPermissionStatus.denied ||
      this == GalleryPermissionStatus.permanentlyDenied ||
      this == GalleryPermissionStatus.restricted;

  /// A short badge text (`Allowed`, `Partial`, `Blocked`, `N/A`).
  String get badgeText => switch (this) {
    GalleryPermissionStatus.granted => 'Allowed',
    GalleryPermissionStatus.limited => 'Partial',
    GalleryPermissionStatus.denied => 'Blocked',
    GalleryPermissionStatus.permanentlyDenied => 'Blocked',
    GalleryPermissionStatus.restricted => 'Restricted',
    GalleryPermissionStatus.unsupported => 'N/A',
  };
}

/// Guidance copy for the permission screen, keyed by the raw enum so the
/// screen can show it without constructing a [GalleryPermissionResult].
extension GalleryPermissionStatusGuidance on GalleryPermissionStatus {
  /// A one-line explanation of what the user can do next for this status.
  String get nextStepHint {
    switch (this) {
      case GalleryPermissionStatus.granted:
      case GalleryPermissionStatus.limited:
        return 'Screenshot Brain can read your screenshots.';
      case GalleryPermissionStatus.permanentlyDenied:
        return 'Enable photo access in system settings to continue.';
      case GalleryPermissionStatus.restricted:
        return 'Gallery access is restricted by device policy.';
      case GalleryPermissionStatus.unsupported:
        return 'This platform reads screenshots directly from disk.';
      case GalleryPermissionStatus.denied:
        return 'Tap Allow Access to scan your screenshots.';
    }
  }
}
