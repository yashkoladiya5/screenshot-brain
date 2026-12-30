import 'package:flutter/material.dart';

/// A magnetic slider: dragging horizontally sets [value] (0.0-1.0, clamped)
/// and reports it through [onChanged], while the active track stretches to
/// meet the thumb along a bezier whose pull scales with drag velocity
/// (clamped to ±3 px/ms).
///
/// On release the rubber band settles over a 500 ms elastic spring — or
/// instantly under reduced motion, which also disables the velocity stretch
/// while dragging. A zero-width or NaN-position slider ignores input instead
/// of emitting NaN. The track draws in [inactiveColor] with the fill in
/// [activeColor] (default pink). Screen readers hear a slider with the
/// rounded percentage, adjustable in 5% steps, labelled [semanticLabel]
/// (default "Slider").
class SbMagneticSlider extends StatefulWidget {
  /// Current value; clamped into 0.0-1.0 for display and dragging.
  final double value;

  /// Called with the new value while dragging and on semantic nudges.
  final ValueChanged<double> onChanged;

  /// Width of the track; defaults to filling the parent.
  final double width;

  /// Height of the track (thumb diameter); defaults to 60.
  final double height;

  /// Color of the filled left track; defaults to pink.
  final Color activeColor;

  /// Color of the unfilled right track; defaults to pale pink.
  final Color inactiveColor;

  /// Accessibility label; defaults to `Slider`.
  final String? semanticLabel;

  const SbMagneticSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.width = double.infinity,
    this.height = 60.0,
    this.activeColor = const Color(0xFFE91E63),
    this.inactiveColor = const Color(0xFFFCE4EC),
    this.semanticLabel,
  });

  @override
  State<SbMagneticSlider> createState() => _SbMagneticSliderState();
}

class _SbMagneticSliderState extends State<SbMagneticSlider>
    with TickerProviderStateMixin {
  late AnimationController _springController;
  bool _reduceMotion = false;

  double _dragVelocity = 0.0;
  double _lastDragPosition = 0.0;
  int _lastDragTime = 0;
  bool _isDragging = false;
  double _magneticPull = 0.0;

  @override
  void initState() {
    super.initState();
    _springController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _springController.addListener(() {
      if (!mounted) return;
      setState(() {
        _magneticPull = _springController.value * _dragVelocity * 10.0;
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void dispose() {
    _springController.dispose();
    super.dispose();
  }

  void _updateValue(double dx, double maxWidth) {
    if (!maxWidth.isFinite || maxWidth <= 0 || !dx.isFinite) return;
    double newValue = (dx / maxWidth).clamp(0.0, 1.0);

    // Reduced motion keeps the track rigid: no velocity-based stretch.
    final int currentTime = DateTime.now().millisecondsSinceEpoch;
    if (!_reduceMotion && _lastDragTime > 0) {
      final double deltaDistance = dx - _lastDragPosition;
      final int deltaTime = currentTime - _lastDragTime;

      if (deltaTime > 0) {
        final double velocity = deltaDistance / deltaTime;
        _dragVelocity = velocity.clamp(-3.0, 3.0);

        setState(() {
          _magneticPull =
              _dragVelocity * 15.0; // Dynamic stretching based on speed
        });
      }
    }

    _lastDragPosition = dx;
    _lastDragTime = currentTime;

    widget.onChanged(newValue);
  }

  void _onPanStart(DragStartDetails details, BoxConstraints constraints) {
    setState(() => _isDragging = true);
    _springController.stop();
    _updateValue(details.localPosition.dx, constraints.maxWidth);
  }

  void _onPanUpdate(DragUpdateDetails details, BoxConstraints constraints) {
    _updateValue(details.localPosition.dx, constraints.maxWidth);
  }

  void _onPanEnd(DragEndDetails details) {
    setState(() {
      _isDragging = false;
      _lastDragTime = 0;
    });

    if (_reduceMotion) {
      // Settle the rubber band instantly instead of springing.
      _springController.stop();
      setState(() {
        _magneticPull = 0.0;
      });
      return;
    }

    // Spring back to normal shape
    _springController.value = 1.0;
    _springController.animateTo(0.0, curve: Curves.elasticOut);
  }

  @override
  Widget build(BuildContext context) {
    final safeValue = widget.value.isFinite
        ? widget.value.clamp(0.0, 1.0)
        : 0.0;
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        return Semantics(
          slider: true,
          label: widget.semanticLabel ?? 'Slider',
          value: '${(safeValue * 100).round()}%',
          increasedValue:
              '${((safeValue + 0.05).clamp(0.0, 1.0) * 100).round()}%',
          decreasedValue:
              '${((safeValue - 0.05).clamp(0.0, 1.0) * 100).round()}%',
          onIncrease: safeValue >= 1
              ? null
              : () => widget.onChanged((safeValue + 0.05).clamp(0.0, 1.0)),
          onDecrease: safeValue <= 0
              ? null
              : () => widget.onChanged((safeValue - 0.05).clamp(0.0, 1.0)),
          child: GestureDetector(
            onPanStart: (details) => _onPanStart(details, constraints),
            onPanUpdate: (details) => _onPanUpdate(details, constraints),
            onPanEnd: _onPanEnd,
            onPanCancel: () => _onPanEnd(DragEndDetails()),
            child: SizedBox(
              width: widget.width,
              height: height,
              child: CustomPaint(
                painter: _MagneticSliderPainter(
                  value: safeValue,
                  activeColor: widget.activeColor,
                  inactiveColor: widget.inactiveColor,
                  magneticPull: _magneticPull,
                  isDragging: _isDragging,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MagneticSliderPainter extends CustomPainter {
  final double value;
  final Color activeColor;
  final Color inactiveColor;
  final double magneticPull;
  final bool isDragging;

  _MagneticSliderPainter({
    required this.value,
    required this.activeColor,
    required this.inactiveColor,
    required this.magneticPull,
    required this.isDragging,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double thumbRadius = size.height / 2;

    // Draw inactive track
    final Paint inactivePaint = Paint()
      ..color = inactiveColor
      ..style = PaintingStyle.fill;

    final RRect trackRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, size.height * 0.25, size.width, size.height * 0.5),
      Radius.circular(size.height * 0.25),
    );
    canvas.drawRRect(trackRect, inactivePaint);

    final double thumbCenter =
        thumbRadius + (size.width - thumbRadius * 2) * value;

    // Draw active track that magnetically attaches to the thumb
    final Paint activePaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.fill;

    final Path activePath = Path();
    activePath.moveTo(0, size.height * 0.25);
    activePath.lineTo(
      thumbCenter - thumbRadius - magneticPull.abs(),
      size.height * 0.25,
    );

    // Bezier curve to magnetic thumb
    activePath.cubicTo(
      thumbCenter - thumbRadius,
      size.height * 0.25,
      thumbCenter - thumbRadius,
      0,
      thumbCenter + magneticPull,
      0,
    );

    activePath.lineTo(thumbCenter + magneticPull, size.height);

    activePath.cubicTo(
      thumbCenter - thumbRadius,
      size.height,
      thumbCenter - thumbRadius,
      size.height * 0.75,
      thumbCenter - thumbRadius - magneticPull.abs(),
      size.height * 0.75,
    );

    activePath.lineTo(0, size.height * 0.75);
    activePath.close();

    canvas.drawPath(activePath, activePaint);

    // Draw the Thumb
    final Paint thumbPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final Paint thumbShadow = Paint()
      ..color = activeColor.withValues(alpha: 0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

    final Offset thumbOffset = Offset(
      thumbCenter + magneticPull,
      size.height / 2,
    );

    // Scale thumb slightly when dragging
    final double currentRadius = isDragging
        ? thumbRadius * 0.8
        : thumbRadius * 0.9;

    canvas.drawCircle(thumbOffset, currentRadius, thumbShadow);
    canvas.drawCircle(thumbOffset, currentRadius, thumbPaint);

    // Inner dot
    canvas.drawCircle(thumbOffset, currentRadius * 0.3, activePaint);
  }

  @override
  bool shouldRepaint(covariant _MagneticSliderPainter oldDelegate) {
    return oldDelegate.value != value ||
        oldDelegate.magneticPull != magneticPull ||
        oldDelegate.isDragging != isDragging ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.inactiveColor != inactiveColor;
  }
}
