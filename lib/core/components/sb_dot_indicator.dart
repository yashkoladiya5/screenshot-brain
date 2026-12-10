import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbDotIndicator extends StatelessWidget {
  final int itemCount;
  final int currentIndex;
  final Color? activeColor;
  final Color? inactiveColor;
  final double dotSize;
  final double activeDotWidth;
  final double spacing;

  /// Accessibility label; defaults to `Page N of M`.
  final String? semanticLabel;

  /// Optional tap handler; when supplied each dot gets a full-height touch
  /// target and can jump directly to a page.
  final ValueChanged<int>? onDotTapped;

  const SbDotIndicator({
    super.key,
    required this.itemCount,
    required this.currentIndex,
    this.activeColor,
    this.inactiveColor,
    this.dotSize = 8.0,
    this.activeDotWidth = 24.0,
    this.spacing = 6.0,
    this.semanticLabel,
    this.onDotTapped,
  }) : assert(itemCount > 0);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final active = activeColor ?? colorScheme.primary;
    final inactive =
        inactiveColor ?? colorScheme.outlineVariant.withValues(alpha: 0.5);
    // Clamp a stale index so the announcement and the highlighted dot agree
    // even after the page count shrinks (e.g. a filtered carousel).
    final safeIndex = currentIndex.clamp(0, itemCount - 1);
    final duration = SBAnimations.respectReducedMotion(
      context,
      SBAnimations.slow,
    );

    return Semantics(
      container: true,
      label: semanticLabel ?? 'Page ${safeIndex + 1} of $itemCount',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var index = 0; index < itemCount; index++)
            _dot(
              context,
              index: index,
              isSelected: safeIndex == index,
              active: active,
              inactive: inactive,
              duration: duration,
            ),
        ],
      ),
    );
  }

  Widget _dot(
    BuildContext context, {
    required int index,
    required bool isSelected,
    required Color active,
    required Color inactive,
    required Duration duration,
  }) {
    final dot = AnimatedContainer(
      duration: duration,
      curve: Curves.easeOutCubic,
      margin: EdgeInsets.symmetric(horizontal: spacing / 2),
      height: dotSize,
      width: isSelected ? activeDotWidth : dotSize,
      decoration: BoxDecoration(
        color: isSelected ? active : inactive,
        borderRadius: BorderRadius.circular(dotSize / 2),
      ),
    );
    final onTap = onDotTapped;
    if (onTap == null) return dot;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onTap(index),
      child: SizedBox(
        height: SBSizes.minTouchTarget,
        child: Center(child: dot),
      ),
    );
  }
}
