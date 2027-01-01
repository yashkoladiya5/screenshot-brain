import 'package:flutter/material.dart';

/// The app's spacing scale, in logical pixels, from hairline gaps to
/// section-level breathing room.
///
/// Screens should pick a step from the scale rather than an ad-hoc number;
/// [snap] rounds an arbitrary gap to the nearest step for audit tools and
/// imported values.
class SBSpacing {
  SBSpacing._();

  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 40;
  static const double massive = 48;

  /// Completes the scale past [massive] for section-level gaps on the
  /// dashboard and category grids.
  static const double colossal = 64;

  /// All steps in ascending order, for tests and spacing audits.
  static const List<double> scale = [
    xxs,
    xs,
    sm,
    md,
    lg,
    xl,
    xxl,
    xxxl,
    huge,
    massive,
    colossal,
  ];

  /// Snaps an arbitrary gap to the nearest step on the scale so ad-hoc
  /// paddings stay visually consistent with the rest of the app.
  static double snap(double value) {
    // A non-finite gap cannot be snapped meaningfully; return 0 so callers
    // get a valid padding instead of the first scale step by accident.
    if (!value.isFinite) return 0;
    var best = scale.first;
    var bestDelta = (value - best).abs();
    for (final step in scale) {
      final delta = (value - step).abs();
      if (delta < bestDelta) {
        best = step;
        bestDelta = delta;
      }
    }
    return best;
  }
}

/// The corner-radius scale used by cards, inputs and sheets, plus the
/// helpers that derive a pill radius from a height and clamp a radius to a
/// widget's shortest side.
class SBRadius {
  SBRadius._();

  static const double xs = 6;
  static const double sm = 8;
  static const double md = 10;
  static const double lg = 12;
  static const double xl = 16;
  static const double xxl = 20;

  /// Continues the radius scale past [xxl] (24) for larger sheets/cards.
  static const double xxxl = 24;
  static const double full = 999;

  /// Radius for a pill-shaped control of the given [height].
  static double pill(double height) =>
      height.isFinite && height > 0 ? height / 2 : 0;

  /// Clamps a radius so it never exceeds half the shortest side, which is
  /// what Flutter does internally but silently distorts gradients.
  static double clampToSize(double radius, double shortestSide) {
    if (!shortestSide.isFinite || shortestSide <= 0) return 0;
    if (!radius.isFinite || radius <= 0) return 0;
    final limit = shortestSide / 2;
    return radius > limit ? limit : radius;
  }
}

/// Fixed component dimensions (icons, avatars, buttons, thumbnails, the
/// content column width) shared so a control keeps the same footprint across
/// screens.
class SBSizes {
  SBSizes._();

  static const double iconSm = 16;
  static const double iconMd = 20;
  static const double iconLg = 24;
  static const double iconXl = 28;
  static const double iconXxl = 32;

  static const double avatarSm = 28;
  static const double avatarMd = 36;

  static const double buttonHeight = 48;
  static const double inputHeight = 48;
  static const double minTouchTarget = 44;

  static const double dividerThickness = 1;
  static const double borderWidth = 1;

  /// Thumbnail edge in the compact library list.
  static const double thumbnailSm = 48;

  /// Thumbnail edge in the comfortable library list and category cards.
  static const double thumbnailMd = 64;

  /// Largest edge for a thumbnail tile in the grid layout.
  static const double thumbnailLg = 120;

  /// Width of a side rail (tablet/desktop navigation) instead of the bottom
  /// bar, matching Material 3's navigation rail footprint.
  static const double navRailWidth = 80;

  /// Height of the sticky search field above the library list.
  static const double searchBarHeight = 44;

  /// Maximum width of the content column on tablets and desktop windows.
  static const double contentMaxWidth = 720;
}

/// Layout breakpoints shared by the screenshot grid, category grid and
/// navigation shell. Kept here so a screen never invents its own 600/840.
class SBBreakpoints {
  SBBreakpoints._();

  /// Below this width layouts use the compact single/dual-column form.
  static const double compact = 600;

  /// At or above this width the app can afford side-by-side panes.
  static const double expanded = 840;

  /// Tile width bounds for the screenshot library grid.
  static const double libraryTileMin = 140;
  static const double libraryTileMax = 220;

  /// Tile width bounds for the category cards.
  static const double categoryTileMin = 150;
  static const double categoryTileMax = 240;
}

/// Typographic scale consumed by [ScreenshotBrainTheme] when building the
/// [TextTheme], and available to dashboard/category screens for one-off
/// styles (stat values, section labels, captions).
class SBTypography {
  SBTypography._();

  static const double displayLarge = 34;
  static const double displayMedium = 28;
  static const double displaySmall = 24;

  static const double headlineLarge = 22;
  static const double headlineMedium = 20;
  static const double headlineSmall = 18;

  static const double titleLarge = 17;
  static const double titleMedium = 15;
  static const double titleSmall = 14;

  static const double bodyLarge = 16;
  static const double bodyMedium = 14;
  static const double bodySmall = 13;

  static const double labelLarge = 14;
  static const double labelMedium = 12;
  static const double labelSmall = 11;

  /// Larger numeric emphasis used by dashboard stat tiles.
  static const double statValue = 28;
  static const double caption = 11;

  static const FontWeight weightBold = FontWeight.w700;
  static const FontWeight weightSemibold = FontWeight.w600;
  static const FontWeight weightMedium = FontWeight.w500;

}

/// Motion tokens: the standard durations and curves, plus
/// [respectReducedMotion], which collapses an animation to zero when the
/// platform asks for reduced motion.
class SBAnimations {
  SBAnimations._();

  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 200);
  static const Duration slow = Duration(milliseconds: 300);

  /// Page/sheet transitions that need more weight than [slow].
  static const Duration deliberate = Duration(milliseconds: 450);

  /// Long-lived ambient loops (breathing backgrounds, idle pulses) where the
  /// motion should be noticeable but never distracting.
  static const Duration ambient = Duration(milliseconds: 1800);

  /// The duration to actually use for an animation on the current platform:
  /// zero when the user has asked the OS to reduce motion, so decorative
  /// transitions become instant without changing layout.
  static Duration respectReducedMotion(
    BuildContext context,
    Duration duration,
  ) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return reduce ? Duration.zero : duration;
  }

  static const Curve easeOut = Curves.easeOut;
  static const Curve easeInOut = Curves.easeInOut;

  /// Springy overshoot for playful confirmations (checkmarks, counters).
  static const Curve spring = Curves.easeOutBack;

}
