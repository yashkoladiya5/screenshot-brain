import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/theme/app_colors.dart';
import 'package:screenshot_brain/core/utils/color_utils.dart';

/// Tests for [ColorUtils] and the brightness-aware [AppColors] status tones:
/// hex parsing (3/6/8-digit, whitespace, case), serialization, HSL lighten/
/// darken, WCAG luminance and contrast helpers, readable ink selection,
/// blending, mixing and tinting — including out-of-range and NaN inputs.
void main() {
  group('AppColors brightness-aware status tones', () {
    test('light mode uses the darkened AA status hues', () {
      expect(AppColors.successFor(Brightness.light), AppColors.lightSuccess);
      expect(AppColors.warningFor(Brightness.light), AppColors.lightWarning);
      expect(AppColors.errorFor(Brightness.light), AppColors.lightError);
    });

    test('dark mode keeps the bright status hues', () {
      expect(AppColors.successFor(Brightness.dark), AppColors.success);
      expect(AppColors.warningFor(Brightness.dark), AppColors.warning);
      expect(AppColors.errorFor(Brightness.dark), AppColors.error);
    });
  });

  group('ColorUtils.fromHex', () {
    test('parses #RRGGBB with full alpha', () {
      expect(ColorUtils.fromHex('#FF8800'), const Color(0xFFFF8800));
      expect(ColorUtils.fromHex('0F172A'), const Color(0xFF0F172A));
    });

    test('parses #RGB shorthand by expanding each nibble', () {
      expect(ColorUtils.fromHex('#F00'), const Color(0xFFFF0000));
      expect(ColorUtils.fromHex('#abc'), const Color(0xFFAABBCC));
      expect(ColorUtils.fromHex('#fff'), const Color(0xFFFFFFFF));
    });

    test('parses #AARRGGBB keeping explicit alpha', () {
      expect(ColorUtils.fromHex('#80FF0000'), const Color(0x80FF0000));
      expect(ColorUtils.fromHex('#00112233'), const Color(0x00112233));
    });

    test('is case-insensitive and tolerates whitespace', () {
      expect(ColorUtils.fromHex(' #ff8800 '), const Color(0xFFFF8800));
      expect(ColorUtils.fromHex('#fF8800'), ColorUtils.fromHex('#FF8800'));
    });

    test('rejects malformed input with FormatException', () {
      expect(() => ColorUtils.fromHex(''), throwsFormatException);
      expect(() => ColorUtils.fromHex('#'), throwsFormatException);
      expect(() => ColorUtils.fromHex('#12'), throwsFormatException);
      expect(() => ColorUtils.fromHex('#1234'), throwsFormatException);
      expect(() => ColorUtils.fromHex('#12345'), throwsFormatException);
      expect(() => ColorUtils.fromHex('#1234567'), throwsFormatException);
      expect(() => ColorUtils.fromHex('#GGHHII'), throwsFormatException);
      expect(() => ColorUtils.fromHex('#-ABC01'), throwsFormatException);
    });

    test('round-trips through toHex', () {
      const color = Color(0x80FF8800);
      expect(ColorUtils.fromHex(ColorUtils.toHex(color)), color);
      expect(ColorUtils.toHex(color, includeAlpha: false), '#FF8800');
    });
  });

  group('ColorUtils darken / lighten', () {
    test('darken reduces lightness and clamps at black', () {
      final darkened = ColorUtils.darken(const Color(0xFF808080), 0.5);
      final hsl = HSLColor.fromColor(darkened);
      expect(hsl.lightness, lessThan(0.501));
      // Already-black stays black (clamped).
      final black = ColorUtils.darken(const Color(0xFF000000), 1.0);
      expect(HSLColor.fromColor(black).lightness, 0.0);
    });

    test('lighten raises lightness and clamps at white', () {
      final lightened = ColorUtils.lighten(const Color(0xFF808080), 0.5);
      expect(HSLColor.fromColor(lightened).lightness, greaterThan(0.499));
      final white = ColorUtils.lighten(const Color(0xFFFFFFFF), 1.0);
      expect(HSLColor.fromColor(white).lightness, 1.0);
    });

    test('preserve hue/saturation, randomColor is opaque', () {
      final original = HSLColor.fromColor(const Color(0xFFFF8800));
      final darkened = HSLColor.fromColor(
        ColorUtils.darken(const Color(0xFFFF8800), 0.2),
      );
      expect(darkened.hue, closeTo(original.hue, 1.0));
      expect(ColorUtils.randomColor().a, 1.0);
    });
  });

  group('WCAG contrast helpers', () {
    test('relativeLuminance anchors black at 0 and white at 1', () {
      expect(ColorUtils.relativeLuminance(const Color(0xFF000000)), 0.0);
      expect(
        ColorUtils.relativeLuminance(const Color(0xFFFFFFFF)),
        closeTo(1.0, 1e-9),
      );
    });

    test('contrastRatio spans 1..21 and is order-independent', () {
      const white = Color(0xFFFFFFFF);
      const black = Color(0xFF000000);
      expect(ColorUtils.contrastRatio(white, black), closeTo(21.0, 0.01));
      expect(ColorUtils.contrastRatio(black, white), closeTo(21.0, 0.01));
      expect(ColorUtils.contrastRatio(white, white), closeTo(1.0, 1e-9));
    });

    test('meetsContrastAA uses 4.5 body and 3.0 large thresholds', () {
      expect(
        ColorUtils.meetsContrastAA(
          const Color(0xFF000000),
          const Color(0xFFFFFFFF),
        ),
        isTrue,
      );
      expect(
        ColorUtils.meetsContrastAA(
          const Color(0xFFFFFFFF),
          const Color(0xFFFFFFFF),
        ),
        isFalse,
      );
      // Mid grey on white is below the body threshold but above large-text.
      const midGrey = Color(0xFF777777);
      expect(
        ColorUtils.meetsContrastAA(midGrey, const Color(0xFFFFFFFF)),
        isFalse,
      );
      expect(
        ColorUtils.meetsContrastAA(
          midGrey,
          const Color(0xFFFFFFFF),
          largeText: true,
        ),
        isTrue,
      );
    });

    test('readableOn picks dark ink on light surfaces and vice versa', () {
      expect(
        ColorUtils.readableOn(const Color(0xFFFFFFFF)),
        const Color(0xFF000000),
      );
      expect(
        ColorUtils.readableOn(const Color(0xFF000000)),
        const Color(0xFFFFFFFF),
      );
    });
  });

  group('blend / mix / tint', () {
    test('blend returns the foreground when opaque and background when clear', () {
      const fg = Color(0xFF112233);
      const bg = Color(0xFFFFFFFF);
      expect(ColorUtils.blend(fg, bg), fg);
      expect(ColorUtils.blend(const Color(0x00112233), bg), bg);
    });

    test('blend composites a translucent foreground over the background', () {
      final blended = ColorUtils.blend(
        const Color(0x80FFFFFF),
        const Color(0xFF000000),
      );
      expect(blended.a, closeTo(1.0, 1e-9));
      expect(blended.r, closeTo(0.502, 0.01));
      expect(blended.g, closeTo(0.502, 0.01));
      expect(blended.b, closeTo(0.502, 0.01));
    });

    test('mix interpolates between two colors and clamps the factor', () {
      const a = Color(0xFF000000);
      const b = Color(0xFFFFFFFF);
      expect(ColorUtils.mix(a, b, 0).r, closeTo(0.0, 1e-9));
      expect(ColorUtils.mix(a, b, 1).r, closeTo(1.0, 1e-9));
      expect(ColorUtils.mix(a, b, 0.5).r, closeTo(0.5, 1e-9));
      expect(ColorUtils.mix(a, b, -2).r, closeTo(0.0, 1e-9));
      expect(ColorUtils.mix(a, b, 3).r, closeTo(1.0, 1e-9));
      expect(ColorUtils.mix(a, b, double.nan).r, closeTo(0.0, 1e-9));
    });

    test('tint blends the accent into the surface at the given strength', () {
      const surface = Color(0xFFFFFFFF);
      const accent = Color(0xFFFF0000);
      final tinted = ColorUtils.tint(accent, surface);
      expect(tinted.r, closeTo(1.0, 1e-9));
      expect(tinted.g, closeTo(0.88, 0.01));
      expect(tinted.b, closeTo(0.88, 0.01));
      final full = ColorUtils.tint(accent, surface, strength: 1);
      expect(full.r, closeTo(1.0, 1e-9));
      expect(full.g, closeTo(0.0, 1e-9));
    });

    test('withOpacity and softFill clamp alpha safely', () {
      const base = Color(0xFF336699);
      expect(ColorUtils.withOpacity(base, 0.5).a, closeTo(0.5, 1e-9));
      expect(ColorUtils.withOpacity(base, 4).a, closeTo(1.0, 1e-9));
      expect(ColorUtils.withOpacity(base, -1).a, closeTo(0.0, 1e-9));
      expect(ColorUtils.withOpacity(base, double.nan).a, closeTo(1.0, 1e-9));

      final soft = ColorUtils.softFill(base);
      expect(soft.a, closeTo(0.14, 1e-6));
      expect(soft.r, closeTo(base.r, 1e-6));
      expect(ColorUtils.softFill(base, alpha: double.nan).a, 0.0);
    });
  });
}
