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
  Color withSafeOpacity(double opacity) =>
      ColorUtils.withOpacity(this, opacity);

  /// `#RRGGBB` uppercase hex, handy for logs and golden-test diagnostics.
  String get hex => ColorUtils.toHex(this, includeAlpha: false);

  /// `#AARRGGBB` uppercase hex including the alpha channel.
  String get hexWithAlpha => ColorUtils.toHex(this, includeAlpha: true);

  /// True when the color is fully transparent.
  bool get isTransparent => a == 0;

  /// True when the color is fully opaque.
  bool get isOpaque => a >= 1;

  /// This color with its alpha replaced by [opacity] (clamped to 0..1).
  ///
  /// Unlike [withSafeOpacity] this keeps the RGB channels untouched, so it is
  /// safe to use on a color that already carries a non-1.0 alpha.
  Color withAlphaValue(double opacity) =>
      withValues(alpha: opacity.clamp(0.0, 1.0));

  /// A slightly lifted variant used for hover and pressed states.
  ///
  /// Lifts towards white in dark mode and towards black in light mode so the
  /// state change is always visible against the surrounding surface.
  Color stateLift({bool dark = true, double amount = 0.08}) =>
      dark ? lighten(amount) : darken(amount);

  /// The same hue at a lower saturation, approximated by mixing towards the
  /// neutral grey of equal luminance. Useful for muted chart series.
  Color get muted => mixWith(readableInk.over(this), 0.35);

  /// A 1px border color derived from this color, readable on any surface.
  Color get hairlineBorder => withAlphaValue(0.24);
}
