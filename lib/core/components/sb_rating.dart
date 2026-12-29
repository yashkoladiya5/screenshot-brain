import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A star-rating display that renders [rating] out of [maxRating] stars,
/// including a half-star icon for fractional values.
///
/// When [onRatingChanged] is provided every star becomes a tappable
/// `InkWell` that reports the 1-based star count, and each star is announced
/// as a selected/not-selected button; otherwise the row is read-only and
/// each star is labelled with its star count for screen readers.
///
/// Inputs are clamped at build time (asserts alone disappear in release
/// builds): a negative [maxRating] renders nothing, a non-finite or
/// out-of-range [rating] is clamped into `0..maxRating`, and [iconSize] is
/// constrained to `8..200` so a bad value can never crash the `Icon`.
class SbRating extends StatelessWidget {
  /// The current rating, from `0` to [maxRating]; fractional values render a
  /// half-star for the partially filled star.
  final double rating;

  /// The total number of stars to render; must be non-negative.
  final int maxRating;

  /// The size of each star icon; clamped to `8..200` at build time.
  final double iconSize;

  /// Color of the filled portion of each star; defaults to `Colors.amber`.
  final Color? activeColor;

  /// Color of the empty star outlines; defaults to
  /// `colorScheme.surfaceContainerHighest`.
  final Color? inactiveColor;

  /// Called with the 1-based star count when a star is tapped. When null the
  /// rating is display-only and no tap handlers are attached.
  final ValueChanged<int>? onRatingChanged;

  const SbRating({
    super.key,
    required this.rating,
    this.maxRating = 5,
    this.iconSize = SBSizes.iconMd,
    this.activeColor,
    this.inactiveColor,
    this.onRatingChanged,
  }) : assert(rating >= 0 && rating <= maxRating);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Assertions disappear in release builds, so clamp the inputs here too:
    // a negative maxRating used to make List.generate throw, and an
    // out-of-range or NaN rating painted an arbitrary icon set.
    final int safeMax = maxRating < 0 ? 0 : maxRating;
    final double safeRating = rating.isFinite
        ? rating.clamp(0.0, safeMax.toDouble()).toDouble()
        : 0.0;
    // Icon asserts on a negative size; the rating inputs above are clamped
    // but the icon size was not.
    final double safeIconSize = iconSize.isFinite && iconSize > 0
        ? iconSize.clamp(8.0, 200.0)
        : SBSizes.iconMd;

    final active = activeColor ?? Colors.amber;
    final inactive = inactiveColor ?? colorScheme.surfaceContainerHighest;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(safeMax, (index) {
        final icon = index < safeRating.floor()
            ? Icons.star_rounded
            : (index < safeRating
                  ? Icons.star_half_rounded
                  : Icons.star_border_rounded);

        final color = index < safeRating.ceil() ? active : inactive;

        final child = Icon(icon, size: safeIconSize, color: color);

        final starLabel = index + 1 == 1 ? '1 star' : '${index + 1} stars';
        if (onRatingChanged != null) {
          return Semantics(
            button: true,
            selected: index < safeRating.round(),
            label: 'Rate $starLabel',
            excludeSemantics: true,
            child: InkWell(
              onTap: () => onRatingChanged!(index + 1),
              borderRadius: BorderRadius.circular(SBRadius.full),
              child: Padding(
                padding: const EdgeInsets.all(SBSpacing.xxs),
                child: child,
              ),
            ),
          );
        }

        return Semantics(
          label: starLabel,
          excludeSemantics: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: SBSpacing.xxs / 2),
            child: child,
          ),
        );
      }),
    );
  }
}
