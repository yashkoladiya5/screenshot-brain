import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/design/tokens.dart';

/// Tests for the design tokens in `tokens.dart`: ascending spacing scale,
/// snapped spacing, radius geometry helpers and size token relationships.
void main() {
  test('spacing scale is strictly ascending', () {
    for (var i = 1; i < SBSpacing.scale.length; i++) {
      expect(SBSpacing.scale[i], greaterThan(SBSpacing.scale[i - 1]));
    }
    expect(SBSpacing.scale.first, SBSpacing.xxs);
    expect(SBSpacing.scale.last, SBSpacing.colossal);
  });

  test('spacing snap chooses the nearest step', () {
    expect(SBSpacing.snap(0), SBSpacing.xxs);
    expect(SBSpacing.snap(3), SBSpacing.xxs);
    expect(SBSpacing.snap(6), SBSpacing.xs);
    expect(SBSpacing.snap(15), SBSpacing.lg);
    expect(SBSpacing.snap(1000), SBSpacing.colossal);
  });

  test('radius helpers stay within the geometry', () {
    expect(SBRadius.pill(48), 24);
    expect(SBRadius.clampToSize(20, 40), 20);
    expect(SBRadius.clampToSize(40, 40), 20);
    expect(SBRadius.clampToSize(10, 0), 0);
    expect(SBRadius.full, greaterThan(SBRadius.xxxl));
  });

  test('size tokens keep their documented relationships', () {
    expect(SBSizes.iconSm, lessThan(SBSizes.iconMd));
    expect(SBSizes.iconMd, lessThan(SBSizes.iconLg));
    expect(SBSizes.avatarSm, lessThan(SBSizes.avatarMd));
    expect(SBSizes.buttonHeight, greaterThanOrEqualTo(SBSizes.minTouchTarget));
    expect(SBSizes.inputHeight, greaterThanOrEqualTo(SBSizes.minTouchTarget));
    expect(SBSizes.thumbnailSm, lessThan(SBSizes.thumbnailMd));
    expect(SBSizes.thumbnailMd, lessThan(SBSizes.thumbnailLg));
    expect(SBSizes.contentMaxWidth, greaterThan(SBSizes.navRailWidth));
    expect(SBSizes.dividerThickness, 1);
  });
}
