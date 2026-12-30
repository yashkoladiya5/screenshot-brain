import 'package:flutter/material.dart';

/// A row of pagination dots: one per [totalPages], the current one widened
/// by [activeWidthMultiplier] (default 3x), tinted [activeColor] with a soft
/// glow, the rest [dotSize] circles in [inactiveColor], morphing over 300 ms
/// (instantly under reduced motion).
///
/// [currentPage] is asserted in range and clamped again at build time, and
/// negative [dotSize]/[activeWidthMultiplier] values render as zero. The row
/// is announced as a live region "Page N of M" (or [semanticLabel]). Requires
/// at least one page.
class SbDotPagination extends StatelessWidget {
  /// Total number of pages/dots to draw.
  final int totalPages;

  /// Index of the current page; must be in [0, totalPages).
  final int currentPage;

  /// Color of the active dot; defaults to the theme's primary.
  final Color? activeColor;

  /// Color of the inactive dots; defaults to a half-alpha surface
  /// container.
  final Color? inactiveColor;

  /// Diameter of an inactive dot; defaults to 8.
  final double dotSize;

  /// Width multiplier applied to the active dot; defaults to 3.
  final double activeWidthMultiplier;

  /// Accessibility label; defaults to `Page N of M`.
  final String? semanticLabel;

  const SbDotPagination({
    super.key,
    required this.totalPages,
    required this.currentPage,
    this.activeColor,
    this.inactiveColor,
    this.dotSize = 8.0,
    this.activeWidthMultiplier = 3.0,
    this.semanticLabel,
  }) : assert(totalPages > 0),
       assert(currentPage >= 0 && currentPage < totalPages);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final active = activeColor ?? colorScheme.primary;
    final inactive =
        inactiveColor ??
        colorScheme.surfaceContainerHighest.withValues(alpha: 0.5);
    final pages = totalPages < 1 ? 1 : totalPages;
    final page = currentPage.clamp(0, pages - 1);
    final size = dotSize < 0 ? 0.0 : dotSize;
    final multiplier = activeWidthMultiplier < 0 ? 0.0 : activeWidthMultiplier;
    final duration = MediaQuery.maybeDisableAnimationsOf(context) ?? false
        ? Duration.zero
        : const Duration(milliseconds: 300);

    return Semantics(
      container: true,
      liveRegion: true,
      label: semanticLabel ?? 'Page ${page + 1} of $pages',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(pages, (index) {
          final isActive = index == page;

          return AnimatedContainer(
            duration: duration,
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 4.0),
            height: size,
            width: isActive ? size * multiplier : size,
            decoration: BoxDecoration(
              color: isActive ? active : inactive,
              borderRadius: BorderRadius.circular(size / 2),
              boxShadow: isActive
                  ? [
                      BoxShadow(
                        color: active.withValues(alpha: 0.3),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
          );
        }),
      ),
    );
  }
}
