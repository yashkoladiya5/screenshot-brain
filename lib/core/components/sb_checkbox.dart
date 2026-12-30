import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A Material checkbox, optionally paired with a [label] (and [subtitle])
/// inside a tappable row: tapping anywhere on the row toggles the box.
///
/// [onChanged] null makes the checkbox display-only (the row dims and
/// ignores taps). [activeColor] defaults to the theme's primary. Without a
/// label the bare box keeps a padded 44 px tap target and [semanticLabel]
/// names it; with a label the whole row is announced as one checked/unchecked
/// toggle ("label. subtitle", or [semanticLabel] when given).
class SbCheckbox extends StatelessWidget {
  /// Whether the box is checked.
  final bool value;

  /// Called with the new state on toggle; null disables interaction.
  final ValueChanged<bool?>? onChanged;

  /// Text shown beside the box; the row is tappable when set.
  final String? label;

  /// Check color; defaults to the theme's primary.
  final Color? activeColor;

  /// Optional trailing description under the label.
  final String? subtitle;

  /// Optional accessibility label when [label] is abbreviated.
  final String? semanticLabel;

  const SbCheckbox({
    super.key,
    required this.value,
    this.onChanged,
    this.label,
    this.activeColor,
    this.subtitle,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final checkbox = Checkbox(
      value: value,
      onChanged: onChanged,
      activeColor: activeColor ?? colorScheme.primary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SBRadius.sm),
      ),
      // A label-less checkbox is its own tap target; shrinkWrap left it at
      // the ~24px box, below the 44px accessibility minimum. With a label the
      // surrounding InkWell supplies the target, so the compact size is fine.
      materialTapTargetSize: label == null
          ? MaterialTapTargetSize.padded
          : MaterialTapTargetSize.shrinkWrap,
    );

    if (label == null) {
      final customLabel = semanticLabel;
      if (customLabel == null) return checkbox;
      return Semantics(label: customLabel, checked: value, child: checkbox);
    }

    final enabled = onChanged != null;
    final announcement = semanticLabel ?? label!;
    return Semantics(
      container: true,
      checked: value,
      enabled: enabled,
      label: subtitle == null ? announcement : '$announcement. $subtitle',
      excludeSemantics: true,
      onTap: enabled ? () => onChanged!(!value) : null,
      child: InkWell(
        onTap: enabled ? () => onChanged!(!value) : null,
        borderRadius: BorderRadius.circular(SBRadius.sm),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            vertical: SBSpacing.xs,
            horizontal: SBSpacing.xxs,
          ),
          child: Row(
            // A flex child inside a min-size Row asserts under unbounded
            // width; the labelled row fills its parent and the text expands.
            mainAxisSize: MainAxisSize.max,
            children: [
              checkbox,
              const SizedBox(width: SBSpacing.sm),
              Expanded(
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
