import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbTab extends StatelessWidget {
  final String label;
  final int count;

  /// Renders the label in the selected tone; the owning TabBar already paints
  /// the indicator, so this only needs to nudge weight.
  final bool selected;

  const SbTab({
    super.key,
    required this.label,
    this.count = 0,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final widthBox = const SizedBox(width: SBSpacing.xs);
    final borderRadius = BorderRadius.circular(SBRadius.full);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleSmall?.copyWith(
            color: selected
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
            fontWeight: selected
                ? SBTypography.weightSemibold
                : SBTypography.weightMedium,
          ),
        ),
        if (count > 0) ...[
          widthBox,
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: SBSpacing.sm,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: colorScheme.primary.withValues(alpha: 0.12),
              borderRadius: borderRadius,
            ),
            child: Text(
              '$count',
              style: textTheme.labelSmall?.copyWith(color: colorScheme.primary),
            ),
          ),
        ],
      ],
    );
  }
}
