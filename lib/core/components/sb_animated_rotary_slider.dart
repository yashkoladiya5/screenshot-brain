import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A rotary (knob-style) slider: a full circle from [min] to [max] that the
/// user sets by tapping or dragging around the ring, with the current value
/// printed in the center and a thumb dot riding the active arc.
///
/// The control is exposed to screen readers as a slider with 40 increase/
/// decrease steps across the range, and values are formatted with one
/// decimal when fractional so `0.5` ranges do not announce as `0`. All
/// inputs are sanitized at build time (asserts disappear in release
/// builds): [value] is clamped into `min..max`, non-finite bounds fall back
/// to sane values, and [strokeWidth] is clamped to the ring's [radius].
class SbAnimatedRotarySlider extends StatefulWidget {
  /// The current value, within `min..max`.
  final double value;

  /// Called with the new value while dragging, tapping or stepping.
  final ValueChanged<double> onChanged;

  /// The value at the top of the ring (0% sweep); defaults to `0`.
  final double min;

  /// The value at a full clockwise sweep back to the top (100%); defaults
  /// to `100` and must be greater than [min].
  final double max;

  /// The ring's radius; the widget's box is `radius * 2 + strokeWidth * 2`
  /// square. Defaults to `100` and must be positive.
  final double radius;

  /// The track's stroke width; defaults to `15` and is clamped to at most
  /// the ring's radius.
  final double strokeWidth;

  /// The active arc, thumb border and center text color; defaults to
  /// `Colors.deepPurpleAccent`.
  final Color activeColor;

  /// The inactive track color; defaults to light grey.
  final Color inactiveColor;

  const SbAnimatedRotarySlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0.0,
    this.max = 100.0,
    this.radius = 100.0,
    this.strokeWidth = 15.0,
    this.activeColor = Colors.deepPurpleAccent,
    this.inactiveColor = const Color(0xFFE0E0E0),
  }) : assert(max > min, 'max must be greater than min'),
       assert(radius > 0, 'radius must be positive');

  @override
  State<SbAnimatedRotarySlider> createState() => _SbAnimatedRotarySliderState();
}

class _SbAnimatedRotarySliderState extends State<SbAnimatedRotarySlider> {
  static const double _startAngle = -math.pi / 2;

  static const int _semanticSteps = 40;

  double get _radius =>
      widget.radius.isFinite && widget.radius > 0 ? widget.radius : 0.0;

  double get _stroke => widget.strokeWidth.isFinite && widget.strokeWidth > 0
      ? widget.strokeWidth.clamp(0.0, _radius)
      : 0.0;

  double get _lower => widget.min.isFinite ? widget.min : 0.0;

  double get _upper {
    final max = widget.max.isFinite ? widget.max : _lower;
    return max < _lower ? _lower : max;
  }

  double get _safeValue {
    final value = widget.value.isFinite ? widget.value : _lower;
    return value.clamp(_lower, _upper);
  }

  // Fractional ranges (0..1) previously rendered as '0' everywhere because
  // the display and semantics used toInt()/toStringAsFixed(0); keep one
  // decimal for non-integer values instead.
  static String _format(double value) {
    if (!value.isFinite) return '0';
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
  }

  void _onPanUpdate(DragUpdateDetails details, Offset center) {
    _onPositionUpdate(details.localPosition, center);
  }

  void _onPositionUpdate(Offset position, Offset center) {
    double angle = math.atan2(position.dy - center.dy, position.dx - center.dx);

    angle = angle - _startAngle;
    if (angle < 0) {
      angle += 2 * math.pi;
    }

    final double percentage = (angle / (2 * math.pi)).clamp(0.0, 1.0);

    final double valueRange = _upper - _lower;
    if (valueRange <= 0) return;
    final double newValue = _lower + (percentage * valueRange);

    widget.onChanged(newValue.clamp(_lower, _upper));
  }

  @override
  Widget build(BuildContext context) {
    final double range = _upper - _lower;
    final double percentage = range <= 0
        ? 0.0
        : ((_safeValue - _lower) / range).clamp(0.0, 1.0);

    final double currentAngle = _startAngle + (percentage * 2 * math.pi);
    final double radius = _radius;
    final double stroke = _stroke;
    final double diameter = radius * 2;
    // The Stack is `diameter + 2 * stroke` wide and centers the painted
    // circle, so the thumb origin needs the stroke inset too.
    final double thumbX =
        stroke + radius + (radius * math.cos(currentAngle)) - stroke;
    final double thumbY =
        stroke + radius + (radius * math.sin(currentAngle)) - stroke;
    final double step = range <= 0 ? 0.0 : range / _semanticSteps;

    return Semantics(
      slider: true,
      label: 'Rotary slider',
      value: _format(_safeValue),
      increasedValue: _format((_safeValue + step).clamp(_lower, _upper)),
      decreasedValue: _format((_safeValue - step).clamp(_lower, _upper)),
      onIncrease: step == 0 || _safeValue >= _upper
          ? null
          : () => widget.onChanged((_safeValue + step).clamp(_lower, _upper)),
      onDecrease: step == 0 || _safeValue <= _lower
          ? null
          : () => widget.onChanged((_safeValue - step).clamp(_lower, _upper)),
      child: GestureDetector(
        // A tap on the ring previously did nothing; jump straight to the
        // touched angle so the slider also works with taps and styluses.
        onPanDown: (details) =>
            _onPositionUpdate(details.localPosition, Offset(radius, radius)),
        onPanUpdate: (details) => _onPanUpdate(details, Offset(radius, radius)),
        child: SizedBox(
          width: diameter + stroke * 2,
          height: diameter + stroke * 2,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size(diameter, diameter),
                painter: _RotarySliderPainter(
                  percentage: percentage,
                  strokeWidth: stroke,
                  activeColor: widget.activeColor,
                  inactiveColor: widget.inactiveColor,
                ),
              ),

              Positioned(
                left: thumbX,
                top: thumbY,
                child: Container(
                  width: stroke * 2,
                  height: stroke * 2,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 5,
                        spreadRadius: 1,
                      ),
                    ],
                    border: Border.all(color: widget.activeColor, width: 2),
                  ),
                ),
              ),

              Center(
                child: Text(
                  _format(_safeValue),
                  style: TextStyle(
                    fontSize: radius * 0.4,
                    fontWeight: FontWeight.bold,
                    color: widget.activeColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RotarySliderPainter extends CustomPainter {
  final double percentage;
  final double strokeWidth;
  final Color activeColor;
  final Color inactiveColor;

  _RotarySliderPainter({
    required this.percentage,
    required this.strokeWidth,
    required this.activeColor,
    required this.inactiveColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = size.width / 2;

    final Paint inactivePaint = Paint()
      ..color = inactiveColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, inactivePaint);

    final Paint activePaint = Paint()
      ..color = activeColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final double sweepAngle = percentage * 2 * math.pi;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweepAngle,
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RotarySliderPainter oldDelegate) {
    return oldDelegate.percentage != percentage ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.inactiveColor != inactiveColor;
  }
}
