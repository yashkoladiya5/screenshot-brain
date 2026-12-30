import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A filter-style chip: an outlined pill with [label], optional leading
/// [icon] and an optional muted [count] pill.
///
/// [selected] tints the background, border and text with [color] (default
/// primary) and can show a leading checkmark via [showCheckWhenSelected];
/// the change animates over [SBAnimations.fast] (instantly under reduced
/// motion). [onTap] makes the chip a button announced as selected/unselected
/// with "label, count" (or [semanticLabel]).
class SbChip extends StatelessWidget {
  /// The chip text.
  final String label;

  /// Optional leading icon tinted by the selection state.
  final IconData? icon;

  /// Accent color for the selected state; defaults to the theme's primary.
  final Color? color;

  /// Tap handler; null makes the chip static.
  final VoidCallback? onTap;

  /// Whether the chip renders in its selected state.
  final bool selected;

  /// Optional count drawn in a muted pill after the label.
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

/// Lays [chips] out in a [Wrap] with consistent gaps; an empty list renders
/// nothing.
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
