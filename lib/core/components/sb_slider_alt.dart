import 'package:flutter/material.dart';

class SbSliderAlt extends StatelessWidget {
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;
  final String? Function(double)? labelFormatter;

  /// Accessibility label describing the setting this slider controls.
  final String? semanticLabel;

  /// Renders the slider dimmed and non-interactive.
  final bool enabled;

  const SbSliderAlt({
    super.key,
    required this.value,
    this.min = 0.0,
    this.max = 1.0,
    this.divisions,
    required this.onChanged,
    this.onChangeEnd,
    this.labelFormatter,
    this.semanticLabel,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final finiteMin = min.isFinite ? min : 0.0;
    final finiteMax = max.isFinite ? max : finiteMin;
    final lower = finiteMin < finiteMax ? finiteMin : finiteMax;
    final upper = finiteMin < finiteMax ? finiteMax : finiteMin;
    final safeValue = value.isFinite ? value.clamp(lower, upper) : lower;
    final safeDivisions = divisions == null || divisions! > 0
        ? divisions
        : null;

    return SliderTheme(
      data: SliderThemeData(
        activeTrackColor: colorScheme.primary,
        inactiveTrackColor: colorScheme.surfaceContainerHighest,
        thumbColor: colorScheme.primary,
        overlayColor: colorScheme.primary.withValues(alpha: 0.2),
        valueIndicatorColor: colorScheme.primary,
        valueIndicatorTextStyle: theme.textTheme.labelMedium?.copyWith(
          color: colorScheme.onPrimary,
          fontWeight: FontWeight.bold,
        ),
        trackHeight: 6.0,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10.0),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 20.0),
      ),
      child: Semantics(
        label: semanticLabel,
        slider: true,
        child: Slider(
          value: safeValue,
          min: lower,
          max: upper,
          divisions: safeDivisions,
          label: labelFormatter != null
              ? labelFormatter!(safeValue)
              : safeValue.toStringAsFixed(1),
          onChanged: enabled ? onChanged : null,
          onChangeEnd: enabled ? onChangeEnd : null,
        ),
      ),
    );
  }
}
