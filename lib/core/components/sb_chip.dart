import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color? color;
  final VoidCallback? onTap;
  final bool selected;

  /// Optional trailing count rendered in a muted pill (e.g. `Bills 12`).
  final int? count;

  /// Shows a selected checkmark before the label.
  final bool showCheckWhenSelected;

  /// Optional screen-reader label when [label] is abbreviated.
  final String? semanticLabel;

  const SbChip({
    super.key,
    required this.label,
    this.icon,
    this.color,
    this.onTap,
    this.selected = false,
    this.count,
    this.showCheckWhenSelected = false,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final chipColor = color ?? colorScheme.primary;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    final widthBox = const SizedBox(width: SBSpacing.xs);
    final borderRadius = BorderRadius.circular(SBRadius.lg);

    return Semantics(
      button: onTap != null,
      enabled: onTap != null,
      selected: selected,
      label: semanticLabel ?? (count == null ? label : '$label, $count'),
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: AnimatedContainer(
            duration: reduceMotion ? Duration.zero : SBAnimations.fast,
            constraints: const BoxConstraints(minHeight: 32),
            padding: const EdgeInsets.symmetric(
              horizontal: SBSpacing.md,
              vertical: SBSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: selected
                  ? chipColor.withValues(alpha: 0.15)
                  : Colors.transparent,
              borderRadius: borderRadius,
              border: Border.all(
                color: selected
                    ? chipColor.withValues(alpha: 0.4)
                    : colorScheme.outlineVariant,
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showCheckWhenSelected && selected) ...[
                  Icon(
                    Icons.check_rounded,
                    size: SBSizes.iconSm,
                    color: chipColor,
                  ),
                  widthBox,
                ],
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: SBSizes.iconSm,
                    color: selected ? chipColor : colorScheme.onSurfaceVariant,
                  ),
                  widthBox,
                ],
                Text(
                  label,
                  style: textTheme.labelMedium?.copyWith(
                    color: selected ? chipColor : colorScheme.onSurfaceVariant,
                    fontWeight: selected
                        ? SBTypography.weightSemibold
                        : SBTypography.weightMedium,
                  ),
                ),
                if (count != null) ...[
                  const SizedBox(width: SBSpacing.xs),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color:
                          (selected ? chipColor : colorScheme.onSurfaceVariant)
                              .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(SBRadius.full),
                    ),
                    child: Text(
                      '$count',
                      style: textTheme.labelSmall?.copyWith(
                        color: selected
                            ? chipColor
                            : colorScheme.onSurfaceVariant,
                        fontWeight: SBTypography.weightSemibold,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Row layout helper for wrapping a set of chips with consistent gaps.
class SbChipWrap extends StatelessWidget {
  const SbChipWrap({
    super.key,
    required this.chips,
    this.spacing = SBSpacing.sm,
    this.runSpacing = SBSpacing.sm,
    this.alignment = WrapAlignment.start,
  });

  final List<Widget> chips;
  final double spacing;
  final double runSpacing;
  final WrapAlignment alignment;

  @override
  Widget build(BuildContext context) {
    if (chips.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: spacing,
      runSpacing: runSpacing,
      alignment: alignment,
      children: chips,
    );
  }
}
