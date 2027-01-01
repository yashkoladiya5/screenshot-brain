import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A range slider with a header readout: a Material [RangeSlider] between
/// bold current-start/current-end labels (formatted with
/// [prefixLabel]/[suffixLabel] and truncated to ints), round white thumbs
/// ringed in [activeColor] with shadows, and the min/max bounds printed
/// beneath.
///
/// Bounds are sanitised — non-finite values fall back, an inverted
/// [min]/[max] is swapped, and a start above the end is swapped — and the
/// handles snap back to [initialStart]/[initialEnd] whenever those or the
/// bounds change, so a parent "Clear filters" reset really resets the
/// slider. A zero or negative [divisions] is treated as continuous,
/// [activeColor] defaults to the theme's primary, and [inactiveColor] to the
/// surface container. Announced as "Range from X to Y" (or [semanticLabel]).
class SbRangeSlider extends StatefulWidget {
  /// Lower bound of the range; defaults are normalised if non-finite.
  final double min;

  /// Upper bound of the range; swapped with [min] when inverted.
  final double max;

  /// Initial and re-applied lower handle position.
  final double initialStart;

  /// Initial and re-applied upper handle position.
  final double initialEnd;

  /// Called with the new range on every drag and semantic adjustment.
  final ValueChanged<RangeValues> onChanged;

  /// Prefix shown before each readout value (e.g. a currency symbol).
  final String? prefixLabel;

  /// Suffix shown after each readout value (e.g. a unit).
  final String? suffixLabel;

  /// Color of the active track, readouts and thumb rings; defaults to the
  /// theme's primary.
  final Color? activeColor;

  /// Color of the inactive track; defaults to the surface container.
  final Color? inactiveColor;

  /// Number of discrete stops; null keeps the slider continuous.
  final int? divisions;

  /// Accessibility label for the pair of handles.
  final String? semanticLabel;

  const SbRangeSlider({
    super.key,
    required this.min,
    required this.max,
    required this.initialStart,
    required this.initialEnd,
    required this.onChanged,
    this.prefixLabel,
    this.suffixLabel,
    this.activeColor,
    this.inactiveColor,
    this.divisions,
    this.semanticLabel,
  });

  @override
  State<SbRangeSlider> createState() => _SbRangeSliderState();
}

class _SbRangeSliderState extends State<SbRangeSlider> {
  late RangeValues _currentValues;

  double get _min => widget.min.isFinite ? widget.min : 0.0;
  double get _max => widget.max.isFinite ? widget.max : _min;
  double get _lower => _min < _max ? _min : _max;
  double get _upper => _min < _max ? _max : _min;

  RangeValues _normalized(double start, double end) {
    final safeStart = start.isFinite ? start : _lower;
    final safeEnd = end.isFinite ? end : _upper;
    final lower = safeStart.clamp(_lower, _upper);
    final upper = safeEnd.clamp(_lower, _upper);
    return lower <= upper
        ? RangeValues(lower, upper)
        : RangeValues(upper, lower);
  }

  @override
  void initState() {
    super.initState();
    _currentValues = _normalized(widget.initialStart, widget.initialEnd);
  }

  @override
  void didUpdateWidget(covariant SbRangeSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A parent that resets the filter (e.g. "Clear") updates initialStart /
    // initialEnd; the old state kept the user's previous handles forever.
    if (widget.initialStart != oldWidget.initialStart ||
        widget.initialEnd != oldWidget.initialEnd ||
        widget.min != oldWidget.min ||
        widget.max != oldWidget.max) {
      _currentValues = _normalized(widget.initialStart, widget.initialEnd);
    }
  }

  String _display(double value) {
    final safe = value.isFinite ? value : _lower;
    return '${widget.prefixLabel ?? ''}${safe.toInt()}'
        '${widget.suffixLabel ?? ''}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final active = widget.activeColor ?? colorScheme.primary;
    final inactive =
        widget.inactiveColor ?? colorScheme.surfaceContainerHighest;
    final divisions = widget.divisions == null || widget.divisions! > 0
        ? widget.divisions
        : null;

    return Semantics(
      container: true,
      label:
          widget.semanticLabel ??
          'Range from ${_display(_currentValues.start)} to '
              '${_display(_currentValues.end)}',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Top Labels
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _display(_currentValues.start),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: active,
                ),
              ),
              Text(
                _display(_currentValues.end),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: active,
                ),
              ),
            ],
          ),
          const SizedBox(height: SBSpacing.sm),

          // Slider
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: active,
              inactiveTrackColor: inactive,
              thumbColor: colorScheme.surface,
              overlayColor: active.withValues(alpha: 0.2),
              trackHeight: 8.0,
              rangeThumbShape: _CustomRangeThumbShape(
                thumbRadius: 12.0,
                borderColor: active,
                borderWidth: 3.0,
              ),
              rangeTrackShape: const RoundedRectRangeSliderTrackShape(),
            ),
            child: RangeSlider(
              values: _currentValues,
              min: _lower,
              max: _upper,
              divisions: divisions,
              onChanged: (RangeValues values) {
                setState(() {
                  _currentValues = values;
                });
                widget.onChanged(values);
              },
            ),
          ),

          // Min/Max Labels
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_lower.toInt()}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  '${_upper.toInt()}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomRangeThumbShape extends RangeSliderThumbShape {
  final double thumbRadius;
  final Color borderColor;
  final double borderWidth;

  const _CustomRangeThumbShape({
    required this.thumbRadius,
    required this.borderColor,
    required this.borderWidth,
  });

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) {
    return Size.fromRadius(thumbRadius);
  }

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    bool isDiscrete = false,
    bool isEnabled = false,
    bool? isOnTop,
    TextDirection? textDirection,
    SliderThemeData? sliderTheme,
    Thumb? thumb,
    bool? isPressed,
  }) {
    final Canvas canvas = context.canvas;

    // Draw shadow
    final Path shadowPath = Path()
      ..addOval(Rect.fromCircle(center: center, radius: thumbRadius));
    canvas.drawShadow(shadowPath, Colors.black, 4.0, true);

    // Draw fill
    final fillPaint = Paint()
      ..color = sliderTheme?.thumbColor ?? Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, thumbRadius, fillPaint);

    // Draw border
    final borderPaint = Paint()
      ..color = borderColor
      ..strokeWidth = borderWidth
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, thumbRadius, borderPaint);
  }
}
