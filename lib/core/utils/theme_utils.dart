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

  /// The color a divider should use on the current surface.
  ///
  /// Falls back to a low-alpha outline when the theme leaves
  /// `dividerColor` at its default, which is invisible on some surfaces.
  static Color dividerColor(BuildContext context) {
    final theme = context.theme;
    final divider = theme.dividerTheme.color ?? theme.dividerColor;
    return divider.isTransparent ? theme.colorScheme.outlineVariant : divider;
  }

  /// A tinted container/background pair for a status [color].
  ///
  /// Returns the fill first and the matching ink second, so callers can do
  /// `final (fill, ink) = ThemeUtils.statusPair(context, color);` and get a
  /// chip that always meets contrast on both themes.
  static (Color fill, Color ink) statusPair(
    BuildContext context,
    Color color, {
    double opacity = 0.14,
  }) {
    final fill = tint(color, opacity: opacity);
    return (fill, color.readableInk);
  }

  /// True when the current theme is light.
  static bool isLightMode(BuildContext context) => !isDarkMode(context);

  /// The elevation a card should use, clamped to the theme's own maximum.
  ///
  /// Material 3 surfaces are tinted by elevation, so an out-of-range value
  /// silently produces a flat card; clamping keeps the intent visible.
  static double cardElevation(BuildContext context, {double preferred = 1}) {
    final theme = context.theme;
    final max = theme.cardTheme.elevation ?? 3.0;
    // `clamp` propagates NaN, which asserts inside Material's elevation
    // animator; resolve invalid requests to a flat card.
    if (!preferred.isFinite) return 0;
    return preferred.clamp(0.0, max.isFinite && max > 0 ? max : 0.0);
  }

  /// A pair of (surface, border) colours for an inset/outlined panel on the
  /// current theme: the card surface with a faint outline, so nested panels
  /// read as distinct layers without a heavy shadow.
  static (Color surface, Color border) panelColors(BuildContext context) {
    final scheme = context.colorScheme;
    return (cardSurface(context), scheme.outlineVariant.withValues(alpha: 0.5));
  }

  /// The foreground ink to use on a filled [color] surface: white on dark
  /// fills, near-black on light ones, resolved from the actual fill rather
  /// than the theme so brand colours stay readable in both modes.
  static Color inkOn(Color color) => color.readableInk;

  /// A subtle vertical gradient (top lighter) for hero cards, built from the
  /// current surface so it blends into the page instead of banding.
  static LinearGradient surfaceGradient(BuildContext context) {
    final scheme = context.colorScheme;
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [scheme.surfaceContainerHigh, scheme.surface],
    );
  }
}

/// Convenience helpers over the panel record returned by
/// [ThemeUtils.panelColors].
extension PanelRecordConvenience on (Color, Color) {
  /// The surface colour of the pair.
  Color get panelSurface => $1;

  /// The border colour of the pair.
  Color get panelBorder => $2;

  /// A one-pixel border decoration for an inset panel.
  BoxDecoration get panelDecoration => BoxDecoration(
    color: $1,
    borderRadius: BorderRadius.circular(12),
    border: Border.all(color: $2),
  );
}
