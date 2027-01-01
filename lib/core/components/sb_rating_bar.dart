import 'package:flutter/material.dart';

/// A star rating row: [rating] filled stars (solid rounded amber by
/// default) out of [maxRating] (default 5, at least 1), each empty star an
/// outline; tapping star N calls [onRatingChanged] with N when a callback is
/// given, and the fill cross-scales in over 200 ms (disabled under reduced
/// motion).
///
/// [rating] is asserted in range and clamped at build time so a stale value
/// after rendering still shows the right fill; a negative [iconSize] renders
/// as zero. The row is announced to screen readers as [semanticLabel]
/// (default "N of M stars").
class SbRatingBar extends StatelessWidget {
  /// Number of filled stars; must be between 0 and [maxRating].
  final int rating;

  /// Total number of stars; defaults to 5 and is floored at 1.
  final int maxRating;

  /// Called with the tapped star's one-based count; null makes it
  /// display-only.
  final ValueChanged<int>? onRatingChanged;

  /// Size of each star; defaults to 24.
  final double iconSize;

  /// Color of filled stars; defaults to amber 600.
  final Color? activeColor;

  /// Color of empty stars; defaults to a half-alpha outline variant.
  final Color? inactiveColor;

  /// Accessibility label; defaults to `N of M stars`.
  final String? semanticLabel;

  const SbRatingBar({
    super.key,
    required this.rating,
    this.maxRating = 5,
    this.onRatingChanged,
    this.iconSize = 24.0,
    this.activeColor,
    this.inactiveColor,
    this.semanticLabel,
  }) : assert(rating >= 0 && rating <= maxRating);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final active = activeColor ?? Colors.amber.shade600;
    final inactive =
        inactiveColor ?? colorScheme.outlineVariant.withValues(alpha: 0.5);
    final maxStars = maxRating < 1 ? 1 : maxRating;
    final safeRating = rating.clamp(0, maxStars);
    final size = iconSize < 0 ? 0.0 : iconSize;
    final duration = MediaQuery.maybeDisableAnimationsOf(context) ?? false
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return Semantics(
      label: semanticLabel ?? '$safeRating of $maxStars stars',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(maxStars, (index) {
          final isFilled = index < safeRating;

          return GestureDetector(
            onTap: onRatingChanged != null
                ? () => onRatingChanged!(index + 1)
                : null,
            child: Padding(
              padding: const EdgeInsets.all(2.0),
              child: AnimatedSwitcher(
                duration: duration,
                transitionBuilder: (child, animation) {
                  return ScaleTransition(scale: animation, child: child);
                },
                child: Icon(
                  isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
                  key: ValueKey<bool>(isFilled),
                  color: isFilled ? active : inactive,
                  size: size,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
