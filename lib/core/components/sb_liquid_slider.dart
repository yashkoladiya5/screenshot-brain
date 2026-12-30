import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A liquid slider: dragging horizontally sets [value] (0.0-1.0, asserted
/// and clamped at build) and reports it through [onChanged], while the
/// liquid fill wobbles organically on a 1.5 s loop and the thumb stretches
/// with drag speed, bouncing back over 300 ms on release.
///
/// Drag velocity is clamped to ±5 px/ms and drives the stretch; a
/// zero-width slider ignores input instead of emitting NaN. Under reduced
/// motion the idle wobble freezes while dragging still works. Screen readers
/// hear a slider with the rounded percentage, adjustable in 10% steps.
/// Non-finite or non-positive geometry renders as zero.
class SbLiquidSlider extends StatefulWidget {
  /// Current fill fraction from 0.0 to 1.0.
  final double value;

  /// Called with the new value while dragging and on semantic nudges.
  final ValueChanged<double> onChanged;

  /// Color of the liquid fill; defaults to deep purple.
  final Color liquidColor;

  /// Fill of the empty track; defaults to light grey.
  final Color backgroundColor;

  /// Width of the track; defaults to filling the parent.
  final double width;

  /// Height of the track; defaults to 80 and sets the corner radius.
  final double height;

  const SbLiquidSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.liquidColor = const Color(0xFF6200EA),
    this.backgroundColor = const Color(0xFFE0E0E0),
    this.width = double.infinity,
    this.height = 80.0,
  }) : assert(value >= 0.0 && value <= 1.0);

  @override
  State<SbLiquidSlider> createState() => _SbLiquidSliderState();
}

class _SbLiquidSliderState extends State<SbLiquidSlider>
    with TickerProviderStateMixin {
  late AnimationController _stretchController;
  late AnimationController _wobbleController;
  bool _reduceMotion = false;

  double _dragVelocity = 0.0;
  double _lastDragPosition = 0.0;
  int _lastDragTime = 0;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();

    // Controls the stretching of the thumb when dragged fast
    _stretchController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    // Controls the organic wobble of the liquid edge
    _wobbleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      // Only the idle liquid wobble is frozen; dragging still stretches the
      // thumb and updates the value.
      _wobbleController
        ..stop()
        ..value = 0.5;
    } else if (!_wobbleController.isAnimating) {
      _wobbleController.repeat();
    }
  }

  @override
  void dispose() {
    _stretchController.dispose();
    _wobbleController.dispose();
    super.dispose();
  }

  void _updateValueFromPosition(double dx, double maxWidth) {
    // A zero-width slider produced Infinity/NaN here, which reached
    // onChanged as an invalid value.
    if (!maxWidth.isFinite || maxWidth <= 0) return;
    // Convert touch X position to a 0.0 to 1.0 value
    double newValue = (dx / maxWidth).clamp(0.0, 1.0);

    // Calculate drag velocity for physics
    final int currentTime = DateTime.now().millisecondsSinceEpoch;
    if (_lastDragTime > 0) {
      final double deltaDistance = dx - _lastDragPosition;
      final int deltaTime = currentTime - _lastDragTime;

      if (deltaTime > 0) {
        final double velocity = deltaDistance / deltaTime;
        setState(() {
          _dragVelocity = velocity.clamp(-5.0, 5.0);
          _stretchController.value = (_dragVelocity.abs() / 5.0).clamp(
            0.0,
            1.0,
          );
        });
      }
    }

    _lastDragPosition = dx;
    _lastDragTime = currentTime;

    widget.onChanged(newValue);
  }

  void _onPanStart(DragStartDetails details, BoxConstraints constraints) {
    setState(() {
      _isDragging = true;
    });
    _updateValueFromPosition(details.localPosition.dx, constraints.maxWidth);
  }

  void _onPanUpdate(DragUpdateDetails details, BoxConstraints constraints) {
    _updateValueFromPosition(details.localPosition.dx, constraints.maxWidth);
  }

  void _onPanEnd(DragEndDetails details) {
    setState(() {
      _isDragging = false;
      _dragVelocity = 0.0;
      _lastDragTime = 0;
    });

    // Bounce the stretch back to normal
    if (_reduceMotion) {
      _stretchController.value = 0.0;
    } else {
      _stretchController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.value.isFinite ? widget.value.clamp(0.0, 1.0) : 0.0;
    final int percent = (value * 100).round();
    final int increasedPercent = ((value + 0.1).clamp(0.0, 1.0) * 100).round();
    final int decreasedPercent = ((value - 0.1).clamp(0.0, 1.0) * 100).round();
    final width = widget.width.isFinite ? widget.width : double.infinity;
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;

    return Semantics(
      slider: true,
      label: 'Slider',
      value: '$percent%',
      increasedValue: '$increasedPercent%',
      decreasedValue: '$decreasedPercent%',
      onIncrease: value >= 1.0
          ? null
          : () => widget.onChanged((value + 0.1).clamp(0.0, 1.0)),
      onDecrease: value <= 0.0
          ? null
          : () => widget.onChanged((value - 0.1).clamp(0.0, 1.0)),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return GestureDetector(
            onPanStart: (details) => _onPanStart(details, constraints),
            onPanUpdate: (details) => _onPanUpdate(details, constraints),
            onPanEnd: _onPanEnd,
            onPanCancel: () => _onPanEnd(DragEndDetails()),
            child: Container(
              width: width,
              height: height,
              decoration: BoxDecoration(
                color: widget.backgroundColor,
                borderRadius: BorderRadius.circular(height / 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: AnimatedBuilder(
                animation: Listenable.merge([
                  _wobbleController,
                  _stretchController,
                ]),
                builder: (context, child) {
                  return CustomPaint(
                    painter: _LiquidSliderPainter(
                      value: value,
                      color: widget.liquidColor,
                      wobbleValue: _wobbleController.value,
                      stretchValue: _stretchController.value,
                      dragVelocity: _dragVelocity,
                      isDragging: _isDragging,
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LiquidSliderPainter extends CustomPainter {
  final double value; // 0.0 to 1.0
  final Color color;
  final double wobbleValue; // 0.0 to 1.0 (continuous animation)
  final double stretchValue; // 0.0 to 1.0 (based on drag speed)
  final double
  dragVelocity; // Negative = dragging left, Positive = dragging right
  final bool isDragging;

  _LiquidSliderPainter({
    required this.value,
    required this.color,
    required this.wobbleValue,
    required this.stretchValue,
    required this.dragVelocity,
    required this.isDragging,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final double fillWidth = size.width * value;

    // If the slider is at 0, draw nothing
    if (fillWidth <= 0) return;

    final Path path = Path();

    // Start at top left
    path.moveTo(0, 0);

    // If we aren't dragging, the edge just has a gentle organic wobble
    // If we are dragging, the edge stretches and leans in the direction of the drag

    // Base X position of the edge
    final double edgeX = fillWidth;

    // How much the liquid stretches forward or backward based on velocity
    // Velocity is capped at +/- 5.0, so this stretches up to 40px
    final double dynamicStretch = dragVelocity * 8.0;

    // We construct the vertical edge of the liquid.
    // We use a cubic bezier curve to make it look like a bulging droplet

    // Top corner of the fill
    path.lineTo(edgeX, 0);

    // The curve. We calculate control points.
    // If dragging right (positive stretch), the center bulges to the right.
    // If dragging left (negative stretch), the center bulges to the left.
    // The wobble adds a continuous breathing effect.

    final double wobbleOffset = math.sin(wobbleValue * 2 * math.pi) * 5.0;

    // We want the bulge to happen in the middle of the height
    final double middleY = size.height / 2;

    // Total horizontal offset for the center point
    final double centerOffsetX =
        edgeX + dynamicStretch + (isDragging ? 0 : wobbleOffset);

    path.cubicTo(
      edgeX + (dynamicStretch * 0.5),
      size.height * 0.2, // Control Point 1 (top curve)
      centerOffsetX,
      size.height * 0.3, // Control Point 2 (entering the bulge)
      centerOffsetX,
      middleY, // Center point of the bulge
    );

    path.cubicTo(
      centerOffsetX,
      size.height * 0.7, // Control Point 1 (leaving the bulge)
      edgeX + (dynamicStretch * 0.5),
      size.height * 0.8, // Control Point 2 (bottom curve)
      edgeX,
      size.height, // Target: bottom corner of the fill
    );

    // Draw back to bottom left
    path.lineTo(0, size.height);

    path.close();

    canvas.drawPath(path, paint);

    // Draw the Thumb (the circle indicator)
    final Paint thumbPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final Paint thumbShadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.2)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    // Thumb position tracks the center of the bulge!
    final Offset thumbCenter = Offset(
      centerOffsetX.clamp(15.0, size.width - 15.0),
      middleY,
    );

    canvas.drawCircle(thumbCenter, 15, thumbShadowPaint); // Shadow
    canvas.drawCircle(thumbCenter, 12, thumbPaint); // Inner circle
  }

  @override
  bool shouldRepaint(covariant _LiquidSliderPainter oldDelegate) {
    return oldDelegate.value != value ||
        oldDelegate.wobbleValue != wobbleValue ||
        oldDelegate.stretchValue != stretchValue ||
        oldDelegate.dragVelocity != dragVelocity ||
        oldDelegate.isDragging != isDragging;
  }
}
