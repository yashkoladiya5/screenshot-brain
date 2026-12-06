import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/utils/platform_utils.dart';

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
}
