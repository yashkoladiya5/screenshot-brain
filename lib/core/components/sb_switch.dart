import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? label;
  final Color? activeColor;

  /// Optional trailing description under the label, for settings rows.
  final String? subtitle;

  /// Optional accessibility label when [label] is abbreviated.
  final String? semanticLabel;

  /// Uses the platform-adaptive switch (Cupertino on iOS/macOS).
  final bool adaptive;

  const SbSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.activeColor,
    this.subtitle,
    this.semanticLabel,
    this.adaptive = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final switchWidget = adaptive
        ? Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeThumbColor: colorScheme.onPrimary,
            activeTrackColor: activeColor ?? colorScheme.primary,
            inactiveThumbColor: colorScheme.outline,
            inactiveTrackColor: colorScheme.surfaceContainerHighest,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          )
        : Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: colorScheme.onPrimary,
            activeTrackColor: activeColor ?? colorScheme.primary,
            inactiveThumbColor: colorScheme.outline,
            inactiveTrackColor: colorScheme.surfaceContainerHighest,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          );

    if (label == null) {
      final customLabel = semanticLabel;
      if (customLabel == null) return switchWidget;
      return Semantics(
        label: customLabel,
        toggled: value,
        enabled: onChanged != null,
        child: switchWidget,
      );
    }

    final announcement = semanticLabel ?? label!;
    return Semantics(
      container: true,
      toggled: value,
      enabled: onChanged != null,
      label: subtitle == null ? announcement : '$announcement. $subtitle',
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
