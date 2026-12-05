import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? label;
  final Color? activeColor;

  /// Optional trailing description under the label, for settings rows.
  final String? subtitle;

  const SbSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.activeColor,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final switchWidget = Switch(
      value: value,
      onChanged: onChanged,
      activeThumbColor: colorScheme.onPrimary,
      activeTrackColor: activeColor ?? colorScheme.primary,
      inactiveThumbColor: colorScheme.outline,
      inactiveTrackColor: colorScheme.surfaceContainerHighest,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );

    if (label == null) return switchWidget;

    return Semantics(
      container: true,
      toggled: value,
      enabled: onChanged != null,
      label: subtitle == null ? label : '$label. $subtitle',
      excludeSemantics: true,
      onTap: onChanged == null ? null : () => onChanged!(!value),
      child: InkWell(
        onTap: onChanged != null ? () => onChanged!(!value) : null,
        borderRadius: BorderRadius.circular(SBRadius.sm),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: SBSpacing.xs,
            horizontal: SBSpacing.xxs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              switchWidget,
              const SizedBox(width: SBSpacing.sm),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: onChanged != null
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
