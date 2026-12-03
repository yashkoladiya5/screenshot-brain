import 'package:flutter/material.dart';

import 'color_utils.dart';

extension ColorExtensions on Color {
  /// Darkens the color by the given [amount] (0.0 to 1.0).
  Color darken([double amount = .1]) => ColorUtils.darken(this, amount);

  /// Lightens the color by the given [amount] (0.0 to 1.0).
  Color lighten([double amount = .1]) => ColorUtils.lighten(this, amount);

  /// WCAG 2.1 relative luminance (0 = black, 1 = white).
  double get luminanceRatio => ColorUtils.relativeLuminance(this);

  /// WCAG contrast ratio of this color against [other] (1.0 to 21.0).
  double contrastWith(Color other) => ColorUtils.contrastRatio(this, other);

  /// True when this color on [background] meets WCAG AA for body text
  /// (4.5:1), or for large text (3:1) when [largeText] is set.
  bool isReadableOn(Color background, {bool largeText = false}) =>
      ColorUtils.meetsContrastAA(this, background, largeText: largeText);

  /// Black or white — whichever reads better on this color.
  Color get readableInk => ColorUtils.readableOn(this);

  /// This color composited over an opaque [background].
  Color over(Color background) => ColorUtils.blend(this, background);

  /// Linear mix towards [other] by [t] (0 = this, 1 = [other]).
  Color mixWith(Color other, double t) => ColorUtils.mix(this, other, t);

  /// This color with its alpha clamped to 0..1 before being applied.
  Color withSafeOpacity(double opacity) => ColorUtils.withOpacity(this, opacity);

  /// `#RRGGBB` uppercase hex, handy for logs and golden-test diagnostics.
  String get hex => ColorUtils.toHex(this, includeAlpha: false);
}
