import 'package:flutter/material.dart';

class SbSlider extends StatelessWidget {
  final double value;
  final ValueChanged<double>? onChanged;
  final double min;
  final double max;
  final int? divisions;
  final String? label;
  final Color? activeColor;

  /// Accessibility label describing what the slider controls.
  final String? semanticLabel;

  /// Optional formatter for the announced value, e.g. `'$value minutes'`.
  final String Function(double value)? semanticFormatter;

  const SbSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0.0,
    this.max = 1.0,
    this.divisions,
    this.label,
    this.activeColor,
    this.semanticLabel,
    this.semanticFormatter,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    // Release-safe normalization: a reversed/corrupt range or an out-of-range
    // value would otherwise assert inside Slider and take the screen down.
    final lower = min < max ? min : max;
    final upper = min < max ? max : min;
    final safeValue = value.clamp(lower, upper);
    final safeDivisions = divisions == null || divisions! > 0
        ? divisions
        : null;

    return SliderTheme(
      data: SliderThemeData(
        activeTrackColor: activeColor ?? colorScheme.primary,
        inactiveTrackColor: colorScheme.surfaceContainerHighest,
        thumbColor: activeColor ?? colorScheme.primary,
        overlayColor: (activeColor ?? colorScheme.primary).withValues(
          alpha: 0.12,
        ),
        valueIndicatorColor: colorScheme.onSurface,
        valueIndicatorTextStyle: theme.textTheme.labelMedium?.copyWith(
          color: colorScheme.surface,
        ),
      ),
      child: Semantics(
        label: semanticLabel,
        slider: true,
        child: Slider(
          value: safeValue,
          onChanged: onChanged,
          min: lower,
          max: upper,
          divisions: safeDivisions,
          label: label,
          semanticFormatterCallback: semanticFormatter,
        ),
      ),
    );
  }
}
