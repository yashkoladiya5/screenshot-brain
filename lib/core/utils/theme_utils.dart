import 'package:flutter/material.dart';

import 'color_extensions.dart';
import 'context_extensions.dart';

/// Theme lookups that need a [BuildContext].
///
/// These delegate to the [BuildContextExtensions] getters so there is exactly
/// one implementation of "is the app dark right now" — the previous copies
/// here re-read `Theme.of(context).brightness` and could drift from the
/// extension the screens actually use.
class ThemeUtils {
  ThemeUtils._();

  /// Checks if the current app theme is dark.
  static bool isDarkMode(BuildContext context) => context.isDark;

  /// The resolved brightness of the current app theme.
  static Brightness brightnessOf(BuildContext context) => context.brightness;

  /// Returns a specific color based on the current theme mode.
  static Color dynamicColor(
    BuildContext context, {
    required Color light,
    required Color dark,
  }) {
    return isDarkMode(context) ? dark : light;
  }

  /// Picks whichever of [light] / [dark] has the better WCAG contrast against
  /// [background] instead of trusting the theme mode.
  ///
  /// Category and merchant colors are fixed across themes, so a light-mode
  /// ink can land on a dark chip; this resolves the ink from the actual
  /// background color.
  static Color readableColorOn(
    Color background, {
    Color light = Colors.white,
    Color dark = Colors.black,
  }) {
    return background.readableInk == Colors.white ? light : dark;
  }

  /// A translucent tint of [color] suitable for chip and badge backgrounds.
  ///
  /// [opacity] is clamped, so animation-driven values can never assert.
  static Color tint(Color color, {double opacity = 0.12}) =>
      color.withSafeOpacity(opacity);

  /// The surface color a card sits on, falling back to the scheme surface
  /// when the theme does not define a card color.
  static Color cardSurface(BuildContext context) {
    final theme = context.theme;
    return theme.cardTheme.color ?? theme.colorScheme.surface;
  }
}
