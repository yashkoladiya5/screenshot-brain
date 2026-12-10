import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbRadio<T> extends StatelessWidget {
  final T value;
  final T? groupValue;
  final ValueChanged<T?>? onChanged;
  final String? label;

  /// Optional trailing description under the label.
  final String? subtitle;
  final Color? activeColor;

  /// Optional accessibility label when [label] is abbreviated.
  final String? semanticLabel;

  const SbRadio({
    super.key,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    this.label,
    this.subtitle,
    this.activeColor,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final radio = RadioGroup<T>(
      groupValue: groupValue,
      onChanged: onChanged ?? (T? newValue) {},
      child: Radio<T>(
        value: value,
        enabled: onChanged != null,
        activeColor: activeColor ?? colorScheme.primary,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );

    if (label == null) {
      final customLabel = semanticLabel;
      if (customLabel == null) return radio;
      return Semantics(
        label: customLabel,
        inMutuallyExclusiveGroup: true,
        checked: value == groupValue,
        child: radio,
      );
    }

    final enabled = onChanged != null;
    final announcement = semanticLabel ?? label!;
    return Semantics(
      container: true,
      inMutuallyExclusiveGroup: true,
      checked: value == groupValue,
      enabled: enabled,
      label: subtitle == null ? announcement : '$announcement. $subtitle',
      excludeSemantics: true,
      child: InkWell(
        onTap: enabled ? () => onChanged!(value) : null,
        borderRadius: BorderRadius.circular(SBRadius.sm),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: SBSpacing.xs,
            horizontal: SBSpacing.sm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              radio,
              const SizedBox(width: SBSpacing.sm),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: enabled
                            ? colorScheme.onSurface
                            : colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
