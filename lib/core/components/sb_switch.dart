import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A themed switch: a Material (or platform-adaptive) toggle with a
/// primary [activeColor] track, on-primary thumb, outline thumb and
/// surface-container track when off, and a compact tap target.
///
/// With a [label], the switch becomes a full-width settings row wrapped in
/// an InkWell — tapping anywhere toggles it — showing the label and an
/// optional [subtitle] beside it; the label dims to 50% when [onChanged] is
/// null (disabled). The row is announced as a single toggled/untoggled
/// control labelled "label. subtitle" (or [semanticLabel], which also works
/// for a bare switch). Without a label and without [semanticLabel], the bare
/// switch is returned as-is. [adaptive] selects the Cupertino-style switch
/// on iOS/macOS.
class SbSwitch extends StatelessWidget {
  /// Whether the switch is on.
  final bool value;

  /// Called with the inverted state on toggle; null disables the control.
  final ValueChanged<bool>? onChanged;

  /// Optional text shown beside the switch; makes the whole row tappable.
  final String? label;

  /// Color of the track when on; defaults to the theme's primary.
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
      final customLabel = semanticLabel?.trim();
      if (customLabel == null || customLabel.isEmpty) return switchWidget;
      return Semantics(
        label: customLabel,
        toggled: value,
        enabled: onChanged != null,
        // The child Switch would otherwise contribute a second node.
        onTap: onChanged == null ? null : () => onChanged!(!value),
        excludeSemantics: true,
        child: switchWidget,
      );
    }

    final announcement = semanticLabel ?? label!;
    final trimmedSubtitle = subtitle?.trim();
    final hasSubtitle = trimmedSubtitle != null && trimmedSubtitle.isNotEmpty;
    return Semantics(
      container: true,
      toggled: value,
      enabled: onChanged != null,
      label: hasSubtitle ? '$announcement. $trimmedSubtitle' : announcement,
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
            // Flexible in a min-size Row asserts under unbounded width; the
            // settings row fills the available width and the label expands
            // into the remaining space.
            mainAxisSize: MainAxisSize.max,
            children: [
              switchWidget,
              const SizedBox(width: SBSpacing.sm),
              Expanded(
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
                    if (hasSubtitle)
                      Text(
                        trimmedSubtitle,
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
