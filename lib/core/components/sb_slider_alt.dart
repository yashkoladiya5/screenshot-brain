import 'package:flutter/material.dart';

/// An alternative Material slider with a slimmer track and smaller thumb:
/// primary active track, surface-container inactive track, a 6 px track,
/// 10 px thumb and 20 px overlay, plus a bold value indicator shown as
/// [labelFormatter] of the current value (or one decimal place by default).
///
/// Bounds are release-safe: non-finite [min] falls back to 0, a non-finite
/// [max] to [min], a reversed range is swapped, a NaN or out-of-range value
/// clamps, and a non-positive [divisions] is treated as continuous.
/// [enabled] false removes both callbacks so the slider renders in the
/// framework's disabled style. Announced as a slider labelled
/// [semanticLabel].
class SbSliderAlt extends StatelessWidget {
  /// Current value; clamped into the normalized range.
  final double value;

  /// Lower bound; defaults to 0.0.
  final double min;

  /// Upper bound; defaults to 1.0.
  final double max;

  /// Number of discrete stops; null (or non-positive) keeps it continuous.
  final int? divisions;

  /// Called with the new value while dragging.
  final ValueChanged<double> onChanged;

  /// Called when the drag ends with the final value.
  final ValueChanged<double>? onChangeEnd;

  /// Formats the value indicator text; defaults to one decimal place.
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
