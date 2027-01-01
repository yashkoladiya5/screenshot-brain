import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A read-only star rating display: [rating] (fractional, 0 to
/// [maxRating]) rendered as solid, half and empty stars (amber 500 for
/// filled, muted outline for empty), followed by the rating to one decimal
/// place and an optional "(N)" review count.
///
/// [rating] is clamped and non-finite values render as 0; [maxRating] is
/// floored at 1 and a negative [iconSize] renders as zero. A non-positive
/// [reviewsCount] is treated as absent. Announced to screen readers as
/// "X out of Y stars, N reviews" (or [semanticLabel]), with the visuals
/// excluded so the value is not read twice.
class SbRatingDisplay extends StatelessWidget {
  /// The numeric rating; fractional values round to the nearest half star.
  final double rating;

  /// Total number of stars; defaults to 5 and is floored at 1.
  final int maxRating;

  /// Size of each star; defaults to 16.
  final double iconSize;

  /// Optional number of reviews shown as "(N)"; non-positive values are
  /// hidden.
  final int? reviewsCount;

  /// Optional accessibility label; defaults to the numeric rating.
  final String? semanticLabel;

  const SbRatingDisplay({
    super.key,
    required this.rating,
    this.maxRating = 5,
    this.iconSize = 16.0,
    this.reviewsCount,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Clamp the rating between 0 and maxRating
    final maxStars = maxRating < 1 ? 1 : maxRating;
    final safeRating = rating.isFinite ? rating : 0.0;
    final clampedRating = safeRating.clamp(0.0, maxStars.toDouble());
    final size = iconSize < 0 ? 0.0 : iconSize;
    final reviews = reviewsCount != null && reviewsCount! > 0
        ? reviewsCount
        : null;
    final announcement =
        semanticLabel ??
        '${clampedRating.toStringAsFixed(1)} out of $maxStars stars'
            '${reviews == null ? '' : ', $reviews reviews'}';

    return Semantics(
      label: announcement,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(maxStars, (index) {
              IconData iconData;
              Color iconColor = Colors.amber.shade500;

              if (index < clampedRating.floor()) {
                iconData = Icons.star_rounded;
              } else if (index == clampedRating.floor() &&
                  clampedRating - index > 0) {
                iconData = Icons.star_half_rounded;
              } else {
                iconData = Icons.star_border_rounded;
                iconColor = colorScheme.outlineVariant.withValues(alpha: 0.5);
              }

              return Icon(iconData, size: size, color: iconColor);
            }),
          ),
          const SizedBox(width: SBSpacing.xs),
          Text(
            clampedRating.toStringAsFixed(1),
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          if (reviews != null) ...[
            const SizedBox(width: SBSpacing.xxs),
            Text(
              '($reviews)',
              style: theme.textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
