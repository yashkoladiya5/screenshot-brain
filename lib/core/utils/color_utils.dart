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
    // Asserts are stripped in release builds; a NaN/out-of-range amount from
    // animation math would reach HSLColor and assert there instead.
    final factor = amount.isFinite ? amount.clamp(0.0, 1.0) : 0.0;
    final hsl = HSLColor.fromColor(color);
    final hslDark = hsl.withLightness((hsl.lightness - factor).clamp(0.0, 1.0));

    return hslDark.toColor();
  }

  /// Lightens a given color by the given percentage (0.0 to 1.0)
  static Color lighten(Color color, [double amount = .1]) {
    assert(amount >= 0 && amount <= 1);
    final factor = amount.isFinite ? amount.clamp(0.0, 1.0) : 0.0;
    final hsl = HSLColor.fromColor(color);
    final hslLight = hsl.withLightness(
      (hsl.lightness + factor).clamp(0.0, 1.0),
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
    // A NaN factor from a division-by-zero in chart geometry would reach
    // Color.from as NaN channels and assert; resolve it to the first colour.
    final factor = t.isFinite ? t.clamp(0.0, 1.0) : 0.0;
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
      color.withValues(alpha: opacity.isFinite ? opacity.clamp(0.0, 1.0) : 1.0);

  /// [color] desaturated toward its own grey by [amount] (0..1).
  ///
  /// Used for "inactive" chips and disabled category dots: the hue is kept
  /// so the item stays recognisable, but the saturation drop reads as muted
  /// without changing the perceived lightness.
  static Color desaturate(Color color, [double amount = .3]) {
    final safeAmount = amount.isFinite ? amount.clamp(0.0, 1.0) : 0.0;
    final factor = 1 - safeAmount;
    final grey = 0.299 * color.r + 0.587 * color.g + 0.114 * color.b;
    return Color.from(
      alpha: color.a,
      red: grey + (color.r - grey) * factor,
      green: grey + (color.g - grey) * factor,
      blue: grey + (color.b - grey) * factor,
    );
  }

  /// A soft tint of [color] suitable for card and chip backgrounds.
  ///
  /// Blends [color] into [surface] at [strength] (default 12%) so the result
  /// inherits the surface's lightness — a tinted card stays legible in both
  /// light and dark themes instead of glowing on one of them.
  static Color tint(Color color, Color surface, {double strength = .12}) =>
      mix(surface, color, strength.isFinite ? strength.clamp(0.0, 1.0) : 0.0);

  /// True when [color] is close enough to [other] to be considered the same
  /// swatch by eye (per-channel distance under [tolerance], 0..1).
  ///
  /// Lets category colours be de-duplicated without exact float equality.
  static bool isSimilar(Color color, Color other, {double tolerance = .04}) {
    return (color.r - other.r).abs() <= tolerance &&
        (color.g - other.g).abs() <= tolerance &&
        (color.b - other.b).abs() <= tolerance;
  }

  /// The first colour in [palette] that is not visually similar to any
  /// colour already in [used], falling back to [palette]'s first entry.
  ///
  /// Keeps auto-assigned category colours distinguishable as the list grows.
  static Color firstDistinct(
    List<Color> palette,
    List<Color> used, {
    double tolerance = .04,
  }) {
    if (palette.isEmpty) return Colors.transparent;
    for (final candidate in palette) {
      final clashes = used.any(
        (existing) => isSimilar(candidate, existing, tolerance: tolerance),
      );
      if (!clashes) return candidate;
    }
    return palette.first;
  }

  static double _pow(double base, double exponent) =>
      math.pow(base, exponent).toDouble();

  /// A translucent version of [color] for soft fills (chips, badges).
  ///
  /// The RGB channels are kept intact and only alpha is applied, so the tint
  /// composites predictably over either theme surface (use [tint] when the
  /// result must inherit the surface's lightness).
  static Color softFill(Color color, {double alpha = .14}) {
    final clamped = alpha.isFinite ? alpha.clamp(0.0, 1.0) : 0.0;
    return color.withValues(alpha: clamped);
  }

  /// The gradient used by hero headers and CTA cards: [color] eased into its
  /// darker shade, left-to-right — one definition so every gradient reads as
  /// the same family instead of each screen inventing its own.
  static LinearGradient brandGradient(
    Color color, {
    double endDarken = .25,
    Alignment begin = Alignment.topLeft,
    Alignment end = Alignment.bottomRight,
  }) {
    return LinearGradient(
      begin: begin,
      end: end,
      colors: [color, darken(color, endDarken)],
    );
  }

  /// Picks a polished pair of related colours for a chart segment: the base
  /// hue and a lighter neighbour, avoiding the flat single-colour bars that
  /// made multi-series charts hard to read.
  static List<Color> chartPair(Color color) => [color, lighten(color, .22)];
}
