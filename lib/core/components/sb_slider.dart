import 'package:flutter/material.dart';

/// A themed Material [Slider]: active track, thumb and overlay in
/// [activeColor] (default the theme's primary), inactive track in the
/// surface container, and a bold value indicator in [label].
///
/// Bounds are release-safe: non-finite [min]/[max] fall back to 0/1, a
/// reversed range is swapped, a NaN or out-of-range [value] clamps, and a
/// zero-width range renders the slider inert instead of dividing by zero in
/// the slider's lerp math. A zero or negative [divisions] is treated as
/// continuous. Announced as a slider labelled [semanticLabel], with
/// [semanticFormatter] formatting the value readout (e.g. units).
class SbSlider extends StatelessWidget {
  /// Current value; clamped into the normalized range.
  final double value;

  /// Called with the new value while dragging; null makes the slider
  /// display-only.
  final ValueChanged<double>? onChanged;

  /// Lower bound; defaults to 0.0.
  final double min;

  /// Upper bound; defaults to 1.0.
  final double max;

  /// Number of discrete stops; null (or non-positive) keeps it continuous.
  final int? divisions;

  /// Value indicator text shown while dragging (e.g. "50%").
  final String? label;

  /// Color of the active track, thumb and overlay; defaults to the theme's
  /// primary.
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
    // Release-safe normalization: a reversed/corrupt range, NaN bounds or a
    // NaN value would otherwise assert inside Slider and take the screen down.
    final finiteMin = min.isFinite ? min : 0.0;
    final finiteMax = max.isFinite ? max : 1.0;
    final lower = finiteMin < finiteMax ? finiteMin : finiteMax;
    final upper = finiteMin < finiteMax ? finiteMax : finiteMin;
    final safeValue = value.isFinite ? value.clamp(lower, upper) : lower;
    final hasRange = upper > lower;
    final safeDivisions = hasRange && (divisions == null || divisions! > 0)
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
          // A zero-width range divides by zero in the slider's lerp math;
          // render it inert instead.
          onChanged: hasRange ? onChanged : null,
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
