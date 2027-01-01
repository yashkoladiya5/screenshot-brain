import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/utils/platform_utils.dart';

/// Tests for [PlatformUtils]: consistent OS predicates, derived capability
/// flags and platform labels matching the host.
void main() {
  test('OS predicates are mutually consistent', () {
    expect(PlatformUtils.isMobile, PlatformUtils.isIOS || PlatformUtils.isAndroid);
    expect(
      PlatformUtils.isDesktop,
      PlatformUtils.isMacOS ||
          PlatformUtils.isWindows ||
          PlatformUtils.isLinux,
    );
    expect(
      PlatformUtils.isIOS &&
          PlatformUtils.isAndroid &&
          PlatformUtils.isMacOS &&
          PlatformUtils.isWindows &&
          PlatformUtils.isLinux,
      isFalse,
    );
  });

  test('derived capability flags follow the platform families', () {
    expect(PlatformUtils.isTouchFirst, PlatformUtils.isMobile || PlatformUtils.isWeb);
    expect(PlatformUtils.supportsFileSystem, !PlatformUtils.isWeb);
    expect(
      PlatformUtils.supportsNativeShare,
      PlatformUtils.isIOS ||
          PlatformUtils.isAndroid ||
          PlatformUtils.isMacOS ||
          PlatformUtils.isWindows,
    );
    expect(PlatformUtils.supportsGalleryPermission, PlatformUtils.isMobile);
    expect(PlatformUtils.hasSystemStatusBar, PlatformUtils.isMobile);
    expect(PlatformUtils.prefersBottomNavigation, PlatformUtils.isMobile);
    expect(PlatformUtils.supportsBackgroundWork, PlatformUtils.isMobile);
    expect(PlatformUtils.needsExplicitBackButton, PlatformUtils.isDesktop || PlatformUtils.isWeb);
  });

  test('labels are non-empty and stable', () {
    expect(PlatformUtils.platformLabel, isNotEmpty);
    expect(PlatformUtils.shareFooterLabel, 'Shared from ${PlatformUtils.platformLabel}');
    expect(PlatformUtils.operatingSystem, isNotEmpty);
    expect(PlatformUtils.shortcutModifier, isNotEmpty);
  });

  test('labels agree with the host platform predicates', () {
    expect(PlatformUtils.isWeb, isFalse);
    expect(PlatformUtils.supportsFileSystem, isTrue);
    expect(PlatformUtils.platformLabel, isNot('Web'));
    expect(PlatformUtils.platformLabel, isNot('Unknown'));
    if (PlatformUtils.isMacOS) {
      expect(PlatformUtils.platformLabel, 'macOS');
      expect(PlatformUtils.operatingSystem, 'macos');
      expect(PlatformUtils.shortcutModifier, '⌘');
      expect(PlatformUtils.isTouchFirst, isFalse);
      expect(PlatformUtils.supportsNativeShare, isTrue);
      expect(PlatformUtils.needsExplicitBackButton, isTrue);
      expect(PlatformUtils.supportsGalleryPermission, isFalse);
      expect(PlatformUtils.supportsBackgroundWork, isFalse);
    }
    if (PlatformUtils.isIOS) {
      expect(PlatformUtils.platformLabel, 'iOS');
      expect(PlatformUtils.shortcutModifier, '⌘');
    }
    if (PlatformUtils.isAndroid) expect(PlatformUtils.platformLabel, 'Android');
    if (PlatformUtils.isWindows) {
      expect(PlatformUtils.platformLabel, 'Windows');
      expect(PlatformUtils.shortcutModifier, 'Ctrl');
    }
    if (PlatformUtils.isLinux) {
      expect(PlatformUtils.platformLabel, 'Linux');
      expect(PlatformUtils.shortcutModifier, 'Ctrl');
    }
  });
}
