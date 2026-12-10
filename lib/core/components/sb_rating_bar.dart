import 'package:flutter/material.dart';

class SbRatingBar extends StatelessWidget {
  final int rating;
  final int maxRating;
  final ValueChanged<int>? onRatingChanged;
  final double iconSize;
  final Color? activeColor;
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
