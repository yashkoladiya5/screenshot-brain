import 'dart:math' as math;

import 'package:flutter/material.dart';

class ColorUtils {
  /// Parses a hex color string into a [Color].
  ///
  /// Accepts `#RGB`, `#RRGGBB` and `#AARRGGBB` (Flutter's ARGB order), with
  /// or without the leading `#`. A 3-digit shorthand is expanded per CSS
  /// (`#abc` -> `#aabbcc`) and gets full alpha; a 6-digit value gets `FF`
  /// alpha so hex colors never silently turn translucent.
  ///
  /// Throws a [FormatException] for anything else (wrong length, non-hex
  /// digits, empty input).
  static Color fromHex(String hex) {
    var value = hex.trim();
    if (value.startsWith('#')) {
      value = value.substring(1);
    }

    String digits;
    switch (value.length) {
      case 3:
        // #RGB shorthand: duplicate each nibble and add full alpha.
        digits =
            'FF${value[0]}${value[0]}${value[1]}${value[1]}${value[2]}${value[2]}';
      case 6:
        // #RRGGBB: opaque by default.
        digits = 'FF$value';
      case 8:
        // #AARRGGBB: alpha channel is explicit.
        digits = value;
      default:
        throw FormatException('Invalid hex color', hex);
    }

    final parsed = int.tryParse(digits, radix: 16);
    if (parsed == null) {
      throw FormatException('Invalid hex color', hex);
    }
    return Color(parsed);
  }

  /// Parses [hex] like [fromHex], returning [fallback] instead of throwing.
  ///
  /// Used for values that arrive from outside the app (theme overrides,
  /// imported settings JSON) where a malformed color must degrade to a sane
  /// default rather than crash the widget that renders it.
  static Color fromHexOr(String hex, {Color fallback = Colors.transparent}) {
    try {
      return fromHex(hex);
    } on FormatException {
      return fallback;
    }
  }

  /// Serializes a [Color] back to `#AARRGGBB` uppercase hex.
  static String toHex(Color color, {bool includeAlpha = true}) {
    final value = color.toARGB32();
    if (includeAlpha) {
      return '#${value.toRadixString(16).padLeft(8, '0').toUpperCase()}';
    }
    return '#${(value & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  /// Darkens a given color by the given percentage (0.0 to 1.0)
  static Color darken(Color color, [double amount = .1]) {
    assert(amount >= 0 && amount <= 1);

    // In newer flutter versions, HSLColor is standard for this
    final hsl = HSLColor.fromColor(color);
    final hslDark = hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0));

    return hslDark.toColor();
  }

  /// Lightens a given color by the given percentage (0.0 to 1.0)
  static Color lighten(Color color, [double amount = .1]) {
    assert(amount >= 0 && amount <= 1);

    final hsl = HSLColor.fromColor(color);
    final hslLight = hsl.withLightness(
      (hsl.lightness + amount).clamp(0.0, 1.0),
    );

    return hslLight.toColor();
  }

  /// Creates a random color with full opacity
  static Color randomColor() {
    return Color(
      (0xFFFFFFFF & DateTime.now().microsecondsSinceEpoch) | 0xFF000000,
    );
  }

  /// WCAG 2.1 relative luminance of [color] (0 = black, 1 = white).
  ///
  /// Channels are linearized with the sRGB transfer function before the
  /// 0.2126/0.7152/0.0722 weighting; skipping that step (a plain weighted
  /// average of the 0-255 channels) overstates the luminance of mid-tones and
  /// makes every contrast check below report a friendlier ratio than the
  /// screen actually shows. Alpha is ignored — callers composite first with
  /// [blend] when the color is translucent.
  static double relativeLuminance(Color color) {
    double channel(double value) =>
        value <= 0.03928 ? value / 12.92 : _pow((value + 0.055) / 1.055, 2.4);
    return 0.2126 * channel(color.r) +
        0.7152 * channel(color.g) +
        0.0722 * channel(color.b);
  }

  /// WCAG contrast ratio between [foreground] and [background], from 1.0
  /// (identical colors) to 21.0 (black on white).
  ///
  /// The lighter luminance is always the numerator, so the result is
  /// order-independent. AA body text needs 4.5, AA large text 3.0.
  static double contrastRatio(Color foreground, Color background) {
    final a = relativeLuminance(foreground);
    final b = relativeLuminance(background);
    final lighter = a > b ? a : b;
    final darker = a > b ? b : a;
    return (lighter + 0.05) / (darker + 0.05);
  }

  /// True when [foreground] on [background] meets WCAG AA for body text.
  static bool meetsContrastAA(
    Color foreground,
    Color background, {
    bool largeText = false,
  }) => contrastRatio(foreground, background) >= (largeText ? 3.0 : 4.5);

  /// Picks whichever of [light] / [dark] reads better on [background].
  ///
  /// Used for text and icons drawn on a category or merchant color that the
  /// app does not control, where a fixed white ink can drop below 3:1.
  static Color readableOn(
    Color background, {
    Color light = Colors.white,
    Color dark = Colors.black,
  }) {
    final onLight = contrastRatio(light, background);
    final onDark = contrastRatio(dark, background);
    return onLight >= onDark ? light : dark;
  }

  /// Composites a translucent [foreground] over an opaque [background].
  ///
  /// Flutter's `Color.alphaBlend` does the same math, but this keeps the
  /// result in the app's own helper surface so contrast checks can be written
  /// without importing `dart:ui` blending semantics at every call site.
  static Color blend(Color foreground, Color background) {
    final alpha = foreground.a;
    if (alpha >= 1.0) return foreground;
    if (alpha <= 0.0) return background;
    return Color.from(
      alpha: 1.0,
      red: foreground.r * alpha + background.r * (1 - alpha),
      green: foreground.g * alpha + background.g * (1 - alpha),
      blue: foreground.b * alpha + background.b * (1 - alpha),
    );
  }

  /// Mixes two colors by [t] (0 = [a], 1 = [b]), clamped to that range.
  static Color mix(Color a, Color b, double t) {
    final factor = t.clamp(0.0, 1.0);
    return Color.from(
      alpha: a.a + (b.a - a.a) * factor,
      red: a.r + (b.r - a.r) * factor,
      green: a.g + (b.g - a.g) * factor,
      blue: a.b + (b.b - a.b) * factor,
    );
  }

  /// [color] with its alpha replaced by [opacity] (clamped to 0..1).
  ///
  /// Prefer this over `withValues(alpha: ...)` when the opacity comes from
  /// animation or data: an out-of-range value would otherwise assert in
  /// debug builds.
  static Color withOpacity(Color color, double opacity) =>
      color.withValues(alpha: opacity.clamp(0.0, 1.0));

  static double _pow(double base, double exponent) =>
      math.pow(base, exponent).toDouble();
}
