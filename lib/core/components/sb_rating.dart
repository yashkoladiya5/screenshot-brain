import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbRating extends StatelessWidget {
  final double rating;
  final int maxRating;
  final double iconSize;
  final Color? activeColor;
  final Color? inactiveColor;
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
