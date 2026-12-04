import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbRadioListItem<T> extends StatelessWidget {
  final String title;
  final String? subtitle;
  final T value;
  final T groupValue;
  final ValueChanged<T?> onChanged;
  final bool isDense;

  /// Optional trailing widget after the title block.
  final Widget? trailing;

  const SbRadioListItem({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    this.isDense = false,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final isSelected = value == groupValue;

    return Semantics(
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      label: subtitle == null ? title : '$title. $subtitle',
      child: InkWell(
        onTap: () => onChanged(value),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: SBSpacing.md,
            vertical: isDense ? SBSpacing.sm : SBSpacing.md,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                height: 24,
                width: 24,
                child: RadioGroup<T>(
                  groupValue: groupValue,
                  onChanged: onChanged,
                  child: Radio<T>(
                    value: value,
                    activeColor: colorScheme.primary,
                    fillColor: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return colorScheme.primary;
                      }
                      return colorScheme.outlineVariant;
                    }),
                  ),
                ),
              ),
              const SizedBox(width: SBSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.w500,
                        color: isSelected
                            ? colorScheme.primary
                            : colorScheme.onSurface,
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
              if (trailing != null) ...[
                const SizedBox(width: SBSpacing.sm),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
