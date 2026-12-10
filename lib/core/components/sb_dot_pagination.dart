import 'package:flutter/material.dart';

class SbDotPagination extends StatelessWidget {
  final int totalPages;
  final int currentPage;
  final Color? activeColor;
  final Color? inactiveColor;
  final double dotSize;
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
