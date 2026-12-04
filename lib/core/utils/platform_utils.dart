import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

/// Platform detection helpers.
///
/// All checks are [kIsWeb]-first: on the web `dart:io` is unavailable and
/// touching [Platform] throws, so every OS getter short-circuits to false
/// there. Off the web the [Platform] lookups are additionally guarded so a
/// host without a concrete OS binding (some test/embedded run contexts)
/// degrades to `false` instead of throwing [UnsupportedError] in debug.
class PlatformUtils {
  /// Checks if the current environment is running on the Web.
  static bool get isWeb => kIsWeb;

  /// Checks if the current platform is iOS (excluding Web).
  static bool get isIOS => _check(() => Platform.isIOS);

  /// Checks if the current platform is Android (excluding Web).
  static bool get isAndroid => _check(() => Platform.isAndroid);

  /// Checks if the current platform is macOS (excluding Web).
  static bool get isMacOS => _check(() => Platform.isMacOS);

  /// Checks if the current platform is Windows (excluding Web).
  static bool get isWindows => _check(() => Platform.isWindows);

  /// Checks if the current platform is Linux (excluding Web).
  static bool get isLinux => _check(() => Platform.isLinux);

  /// Helper to check if the platform is a desktop operating system natively.
  static bool get isDesktop => isMacOS || isWindows || isLinux;

  /// Helper to check if the platform is a mobile operating system natively.
  static bool get isMobile => isIOS || isAndroid;

  /// A lowercase, human-readable platform name safe for logs and debug
  /// banners; returns `web` on the web and `unknown` when the host platform
  /// cannot be determined.
  static String get operatingSystem {
    if (kIsWeb) return 'web';
    try {
      return Platform.operatingSystem;
    } on UnsupportedError {
      return 'unknown';
    }
  }

  /// True when the app runs on a touch-first platform (mobile or web).
  ///
  /// Web is treated as touch-capable because the same build also serves
  /// tablets; hover-only affordances should still be reachable by tap.
  static bool get isTouchFirst => isMobile || isWeb;

  /// True when the platform supports a persistent file system path for
  /// cached thumbnails. Web has no such path, so callers must fall back to
  /// in-memory bytes there.
  static bool get supportsFileSystem => !isWeb;

  /// Short platform label for diagnostics and "shared from" footers.
  static String get platformLabel {
    if (isWeb) return 'Web';
    if (isIOS) return 'iOS';
    if (isAndroid) return 'Android';
    if (isMacOS) return 'macOS';
    if (isWindows) return 'Windows';
    if (isLinux) return 'Linux';
    return 'Unknown';
  }

  /// True when the platform ships a native share sheet the app can rely on
  /// (`share_plus` supports iOS, Android, macOS and Windows).
  static bool get supportsNativeShare =>
      isIOS || isAndroid || isMacOS || isWindows;

  /// True when the platform can request gallery access through
  /// `permission_handler` (mobile only; desktop reads the file system).
  static bool get supportsGalleryPermission => isMobile;

  /// True when the platform renders a system status bar the app can tint.
  static bool get hasSystemStatusBar => isMobile;

  /// True when the platform is a narrow, single-window form factor where
  /// bottom navigation is preferred over a side rail.
  static bool get prefersBottomNavigation => isMobile;

  /// True when the platform can run background work while the app is
  /// backgrounded (mobile only; desktop and web are suspended or closed).
  static bool get supportsBackgroundWork => isMobile;

  /// True when the platform's file picker returns real paths rather than
  /// in-memory bytes, so thumbnails can be cached on disk.
  static bool get hasStableFilePaths => supportsFileSystem && !isWeb;

  /// A short "shared from" footer label, e.g. `Shared from Android`.
  static String get shareFooterLabel => 'Shared from $platformLabel';

  /// True when the platform has no physical back button, so screens must
  /// always render an explicit leading back affordance.
  static bool get needsExplicitBackButton => isDesktop || isWeb;

  /// The default keyboard shortcut modifier label for this platform, e.g.
  /// `⌘` on Apple desktops and `Ctrl` elsewhere. Used in tooltips.
  static String get shortcutModifier {
    if (isMacOS || isIOS) return '⌘';
    return 'Ctrl';
  }

  /// True when the app can write to a user-visible downloads folder without
  /// an extra prompt (desktop and mobile; the web downloads via the browser).
  static bool get supportsDirectExport => isMobile || isDesktop;

  static bool _check(bool Function() test) {
    if (kIsWeb) return false;
    try {
      return test();
    } on UnsupportedError {
      // Debug/embedded fallback: an unqueryable platform is treated as
      // "not this OS" rather than crashing the widget tree.
      return false;
    }
  }
}
