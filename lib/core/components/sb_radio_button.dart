import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A full-width custom radio row: a 24 px ring that thickens to a 6 px
/// primary-colored donut when selected, followed by [label] (bold while
/// selected, w500 otherwise) and an optional [subtitle].
///
/// Tapping calls [onChanged] with [value]; [enabled] false dims the label to
/// 50% and ignores taps. The row keeps a minimum touch target, is announced
/// to screen readers as a mutually-exclusive radio with its checked and
/// enabled state labelled "label. subtitle" (or [semanticLabel]), and its
/// text is excluded so the announcement is not repeated.
class SbRadioButton<T> extends StatelessWidget {
  /// Primary text of the option.
  final String label;

  /// The value this option represents.
  final T value;

  /// The currently selected value of the group.
  final T groupValue;

  /// Called with [value] when the option is selected.
  final ValueChanged<T?> onChanged;

  /// Optional muted description under the label.
  final String? subtitle;

  /// Disables the option and dims its text.
  final bool enabled;

  /// Optional screen-reader label when [label] is abbreviated.
  final String? semanticLabel;

  const SbRadioButton({
    super.key,
    required this.label,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    this.subtitle,
    this.enabled = true,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isSelected = value == groupValue;
    final baseLabel = semanticLabel ?? label;
    final semanticsLabel = subtitle == null || subtitle!.isEmpty
        ? baseLabel
        : '$baseLabel. $subtitle';

    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isSelected,
      enabled: enabled,
      label: semanticsLabel,
      onTap: enabled ? () => onChanged(value) : null,
      excludeSemantics: true,
      child: InkWell(
        onTap: enabled ? () => onChanged(value) : null,
        borderRadius: BorderRadius.circular(SBRadius.sm),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SBSpacing.md,
            vertical: SBSpacing.sm,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: SBSizes.minTouchTarget - SBSpacing.lg,
            ),
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected
                          ? colorScheme.primary
                          : colorScheme.outlineVariant,
                      width: isSelected ? 6 : 2,
                    ),
                    color: Colors.transparent,
                  ),
                ),
                const SizedBox(width: SBSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: enabled
                              ? colorScheme.onSurface
                              : colorScheme.onSurface.withValues(alpha: 0.5),
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: SBSpacing.xxs),
                        Text(
                          subtitle!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
