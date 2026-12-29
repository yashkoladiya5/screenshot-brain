import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A circular (ring) slider: dragging around the ring sets a value from
/// `0.0` (top) to `1.0` (a full clockwise sweep back to the top), with an
/// active arc, a thumb dot and an optional centered [child].
///
/// The control is exposed to screen readers as a slider announcing its
/// percentage, with increase/decrease actions that step by 5%. Values are
/// clamped into `0..1` and non-finite input is treated as `0` or ignored;
/// [strokeWidth] is clamped to the ring's radius so the thumb can never be
/// pushed outside the widget's box.
class SbCircularSlider extends StatefulWidget {
  /// The current value in `0.0..1.0`; clamped and sanitized at build time.
  final double value;

  /// Called with the new value while dragging or stepping.
  final ValueChanged<double> onChanged;

  /// The ring's radius; the widget's box is `radius * 2` square. Defaults
  /// to `100`.
  final double radius;

  /// The track's stroke width; defaults to `15` and is clamped to at most
  /// the ring's radius.
  final double strokeWidth;

  /// The active arc and thumb-glow color; defaults to `colorScheme.primary`.
  final Color? activeColor;

  /// The inactive track color; defaults to `colorScheme.surfaceContainerHighest`.
  final Color? inactiveColor;

  /// Optional widget centered in the ring, e.g. a percentage label.
  final Widget? child;

  /// Accessibility label; defaults to `Circular slider`.
  final String? semanticLabel;

  /// Disables dragging.
  final bool enabled;

  const SbCircularSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.radius = 100.0,
    this.strokeWidth = 15.0,
    this.activeColor,
    this.inactiveColor,
    this.child,
    this.semanticLabel,
    this.enabled = true,
  });

  @override
  State<SbCircularSlider> createState() => _SbCircularSliderState();
}

class _SbCircularSliderState extends State<SbCircularSlider> {
  double _currentValue = 0.0;

  @override
  void initState() {
    super.initState();
    _currentValue = widget.value.isFinite ? widget.value.clamp(0.0, 1.0) : 0.0;
  }

  @override
  void didUpdateWidget(SbCircularSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _currentValue) {
      _currentValue = widget.value.isFinite
          ? widget.value.clamp(0.0, 1.0)
          : 0.0;
    }
  }

  void _setValue(double value) {
    final next = value.isFinite ? value.clamp(0.0, 1.0) : _currentValue;
    setState(() {
      _currentValue = next;
    });
    widget.onChanged(next);
  }

  void _handlePan(Offset localPosition, Size size) {
    // Calculate angle from center
    final center = Offset(size.width / 2, size.height / 2);
    final dx = localPosition.dx - center.dx;
    final dy = localPosition.dy - center.dy;

    // math.atan2 returns angle from -pi to pi.
    // We want 0 at the top (which is -pi/2 in standard cartesian, assuming Y grows down)
    double angle = math.atan2(dy, dx);

    // Shift so 0 is at top (-pi/2)
    angle += math.pi / 2;

    // Normalize to 0 -> 2pi
    if (angle < 0) {
      angle += 2 * math.pi;
    }

    // Convert angle to percentage 0.0 -> 1.0, guarding float overshoot at
    // the wrap point so callers never receive 1.0000000001.
    final percentage = (angle / (2 * math.pi)).clamp(0.0, 1.0);

    setState(() {
      _currentValue = percentage;
    });

    widget.onChanged(percentage);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = widget.activeColor ?? theme.colorScheme.primary;
    final inactive =
        widget.inactiveColor ?? theme.colorScheme.surfaceContainerHighest;

    final radius = widget.radius.isFinite && widget.radius > 0
        ? widget.radius
        : 0.0;
    final strokeWidth = widget.strokeWidth.isFinite && widget.strokeWidth > 0
        ? widget.strokeWidth.clamp(0.0, radius)
        : 0.0;
    final double size = radius * 2;

    return Semantics(
      slider: true,
      enabled: widget.enabled,
      label: widget.semanticLabel ?? 'Circular slider',
      value: '${(_currentValue * 100).round()}%',
      increasedValue:
          '${((_currentValue + 0.05).clamp(0.0, 1.0) * 100).round()}%',
      decreasedValue:
          '${((_currentValue - 0.05).clamp(0.0, 1.0) * 100).round()}%',
      onIncrease: !widget.enabled || _currentValue >= 1
          ? null
          : () => _setValue(_currentValue + 0.05),
      onDecrease: !widget.enabled || _currentValue <= 0
          ? null
          : () => _setValue(_currentValue - 0.05),
      child: GestureDetector(
        onPanDown: widget.enabled
            ? (details) => _handlePan(details.localPosition, Size(size, size))
            : null,
        onPanUpdate: widget.enabled
            ? (details) => _handlePan(details.localPosition, Size(size, size))
            : null,
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Background & Track painter
              CustomPaint(
                size: Size(size, size),
                painter: _CircularSliderPainter(
                  value: _currentValue,
                  strokeWidth: strokeWidth,
                  activeColor: active,
                  inactiveColor: inactive,
                ),
              ),

              // Thumb
              _buildThumb(active, radius, strokeWidth),

              // Child (usually text showing percentage)
              if (widget.child != null) widget.child!,
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThumb(
    Color activeColor,
    double radius,
    double strokeWidth,
  ) {
    // Angle in radians (0 at top, clockwise)
    final double angle = _currentValue * 2 * math.pi - (math.pi / 2);

    // The radius where the center of the thumb should sit
    // A stroke wider than the radius would put the thumb outside the box;
    // clamp to zero so the control still paints instead of asserting.
    final double trackRadius = math.max(0.0, radius - (strokeWidth / 2));

    final double dx = math.cos(angle) * trackRadius;
    final double dy = math.sin(angle) * trackRadius;

    final double thumbRadius = strokeWidth * 0.8;

    return Transform.translate(
      offset: Offset(dx, dy),
      child: Container(
        width: thumbRadius * 2,
        height: thumbRadius * 2,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: activeColor.withValues(alpha: 0.5),
              blurRadius: 8,
              spreadRadius: 2,
            ),
          ],
        ),
      ),
    );
  }
}

class _CircularSliderPainter extends CustomPainter {
  final double value;
  final double strokeWidth;
  final Color activeColor;
  final Color inactiveColor;

  _CircularSliderPainter({
    required this.value,
    required this.strokeWidth,
    required this.activeColor,
    required this.inactiveColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - (strokeWidth / 2);
    if (radius <= 0) return;

    // Draw inactive track (full circle)
    final inactivePaint = Paint()
      ..color = inactiveColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, inactivePaint);

    // Draw active track (arc)
    final activePaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    // Start angle: -pi/2 (Top)
    // Sweep angle: value * 2pi
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      value * 2 * math.pi,
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CircularSliderPainter oldDelegate) {
    return oldDelegate.value != value ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.inactiveColor != inactiveColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
