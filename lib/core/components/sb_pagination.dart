import 'package:flutter/material.dart';
import '../design/tokens.dart';
import 'sb_icon_button.dart';

class SbPagination extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final ValueChanged<int> onPageChanged;

  const SbPagination({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.onPageChanged,
  }) : assert(totalPages >= 1),
       assert(currentPage >= 1 && currentPage <= totalPages);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    // Release builds skip the asserts; clamp so invalid input can never
    // request page 0 or a page past the end.
    final int safeTotal = totalPages < 1 ? 1 : totalPages;
    final int safePage = currentPage.clamp(1, safeTotal);
    final canGoBack = safePage > 1;
    final canGoForward = safePage < safeTotal;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        SbIconButton(
          icon: Icons.chevron_left_rounded,
          // Disabled pages pass enabled:false so the button is announced as
          // disabled and never fires a no-op ripple.
          onPressed: () => onPageChanged(safePage - 1),
          enabled: canGoBack,
          tooltip: 'Previous page',
          color: canGoBack
              ? colorScheme.onSurface
              : colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
          backgroundColor: Colors.transparent,
        ),
        const SizedBox(width: SBSpacing.sm),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: SBSpacing.md,
            vertical: SBSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(SBRadius.sm),
          ),
          child: Semantics(
            liveRegion: true,
            label: 'Page $safePage of $safeTotal',
            child: ExcludeSemantics(
              child: Text(
                'Page $safePage of $safeTotal',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: SBSpacing.sm),
        SbIconButton(
          icon: Icons.chevron_right_rounded,
          onPressed: () => onPageChanged(safePage + 1),
          enabled: canGoForward,
          tooltip: 'Next page',
          color: canGoForward
              ? colorScheme.onSurface
              : colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
          backgroundColor: Colors.transparent,
        ),
      ],
    );
  }
}
