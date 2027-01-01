import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A Material radio option: a radio dot bound to a [RadioGroup] for
/// [value]/[groupValue], with an optional [label] (and [subtitle]) that
/// turns the whole row into an InkWell for easy tapping.
///
/// [onChanged] null makes the option display-only (the row dims to 50% and
/// ignores taps). With a label, the row is announced to screen readers as a
/// mutually-exclusive radio with its checked and enabled state labelled
/// "label. subtitle" (or [semanticLabel]) and its own tap action; without a
/// label the bare radio remains, named by [semanticLabel] when given.
/// [activeColor] defaults to the theme's primary.
class SbRadio<T> extends StatelessWidget {
  /// The value this option represents.
  final T value;

  /// The currently selected value of the group.
  final T? groupValue;

  /// Called with [value] when the option is selected; null disables the
  /// option.
  final ValueChanged<T?>? onChanged;

  /// Optional text shown beside the dot; the row is tappable when set.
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
      final customLabel = semanticLabel?.trim();
      if (customLabel == null || customLabel.isEmpty) return radio;
      return Semantics(
        label: customLabel,
        inMutuallyExclusiveGroup: true,
        checked: value == groupValue,
        enabled: onChanged != null,
        child: radio,
      );
    }

    final enabled = onChanged != null;
    final announcement = semanticLabel ?? label!;
    final trimmedSubtitle = subtitle?.trim();
    final hasSubtitle = trimmedSubtitle != null && trimmedSubtitle.isNotEmpty;
    return Semantics(
      container: true,
      inMutuallyExclusiveGroup: true,
      checked: value == groupValue,
      enabled: enabled,
      label: hasSubtitle ? '$announcement. $trimmedSubtitle' : announcement,
      // Excluding the visual radio also removes its tap action, so the
      // semantics node needs its own.
      onTap: enabled ? () => onChanged!(value) : null,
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
            // A flex child inside a min-size Row asserts under unbounded
            // width; the labelled row fills its parent and the text expands.
            mainAxisSize: MainAxisSize.max,
            children: [
              radio,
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
