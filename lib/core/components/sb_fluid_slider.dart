import 'package:flutter/material.dart';

/// A fluid slider: dragging horizontally moves the thumb and reports the
/// value as [min] + fraction of the range, while dragging vertically
/// stretches the fluid thumb up to ±50 px; on release the stretch springs
/// back over 500 ms with an elastic curve (instantly under reduced motion).
///
/// [enabled] false disables the drag gestures and the semantic actions.
/// Non-finite [min]/[max] are sanitised and an empty range (max <= min)
/// positions the thumb at 0 without dividing by zero. [trackColor] draws the
/// rail and [thumbColor] the fill and thumb. Announced as a slider with the
/// value as a percentage of the range, adjustable through semantic actions
/// in 5% steps (range/20), each rounded to a whole percent.
class SbFluidSlider extends StatefulWidget {
  /// Current value; clamped into [min, max] for display and dragging.
  final double value;

  /// Called with the new value as the thumb is dragged or nudged.
  final ValueChanged<double> onChanged;

  /// Lower bound of the range; defaults to 0.
  final double min;

  /// Upper bound of the range; defaults to 1.
  final double max;

  /// Color of the unfilled track; defaults to grey.
  final Color trackColor;

  /// Color of the filled track and thumb; defaults to blue accent.
  final Color thumbColor;

  /// Accessibility label; defaults to `Slider`.
  final String? semanticLabel;

  /// Disables the drag gesture.
  final bool enabled;

  const SbFluidSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0.0,
    this.max = 1.0,
    this.trackColor = Colors.grey,
    this.thumbColor = Colors.blueAccent,
    this.semanticLabel,
    this.enabled = true,
  });

  @override
  State<SbFluidSlider> createState() => _SbFluidSliderState();
}

class _SbFluidSliderState extends State<SbFluidSlider>
    with SingleTickerProviderStateMixin {
  late AnimationController _bounceController;
  bool _isDragging = false;
  double _dragYOffset = 0.0;
  double _bounceFrom = 0.0;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    // A single listener for the controller's lifetime. The old code attached
    // a fresh listener (through a new CurvedAnimation) on every pan end, so
    // each release leaked one more callback that called setState.
    _bounceController.addListener(() {
      if (!mounted) return;
      final double t = Curves.elasticOut.transform(_bounceController.value);
      setState(() {
        _dragYOffset = _bounceFrom * (1.0 - t);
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
    _bounceController.dispose();
    super.dispose();
  }

  void _updateValue(double localDx, double width) {
    if (width <= 0 || widget.max <= widget.min) return;
    final double percent = (localDx / width).clamp(0.0, 1.0);
    final double newValue = widget.min + (percent * (widget.max - widget.min));
    widget.onChanged(newValue);
  }

  @override
  Widget build(BuildContext context) {
    // Map value to 0.0 - 1.0. An empty range (max == min) has no meaningful
    // position; dividing by it produced NaN, which painted nothing at best
    // and threw on the canvas at worst.
    final min = widget.min.isFinite ? widget.min : 0.0;
    final max = widget.max.isFinite ? widget.max : min;
    final range = max - min;
    final safeValue = widget.value.isFinite ? widget.value : min;
    final percent = range <= 0
        ? 0.0
        : ((safeValue - min) / range).clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        final double height = 40.0;

        final label = '${(percent * 100).round()}%';
        final step = range <= 0 ? 0.0 : range / 20;
        final increasedPercent = range <= 0
            ? 0
            : (((safeValue + step).clamp(min, max) - min) / range * 100)
                  .round();
        final decreasedPercent = range <= 0
            ? 0
            : (((safeValue - step).clamp(min, max) - min) / range * 100)
                  .round();
        return Semantics(
          slider: true,
          enabled: widget.enabled,
          label: widget.semanticLabel ?? 'Slider',
          value: label,
          increasedValue: '$increasedPercent%',
          decreasedValue: '$decreasedPercent%',
          onIncrease: !widget.enabled || range <= 0 || safeValue >= max
              ? null
              : () => widget.onChanged((safeValue + step).clamp(min, max)),
          onDecrease: !widget.enabled || range <= 0 || safeValue <= min
              ? null
              : () => widget.onChanged((safeValue - step).clamp(min, max)),
          child: GestureDetector(
            onPanStart: widget.enabled
                ? (details) {
                    setState(() {
                      _isDragging = true;
                      _dragYOffset = 0.0;
                    });
                    _updateValue(details.localPosition.dx, width);
                  }
                : null,
            onPanUpdate: widget.enabled
                ? (details) {
                    setState(() {
                      // Track vertical movement to stretch the fluid thumb
                      _dragYOffset = (_dragYOffset + details.delta.dy).clamp(
                        -50.0,
                        50.0,
                      );
                    });
                    _updateValue(details.localPosition.dx, width);
                  }
                : null,
            onPanEnd: widget.enabled
                ? (_) {
                    setState(() {
                      _isDragging = false;
                    });
                    if (_reduceMotion) {
                      setState(() {
                        _dragYOffset = 0.0;
                      });
                      return;
                    }
                    // Snap back the vertical stretch
                    _bounceFrom = _dragYOffset;
                    _bounceController.forward(from: 0.0);
                  }
                : null,
            onPanCancel: widget.enabled
                ? () {
                    setState(() {
                      _isDragging = false;
                      _dragYOffset = 0.0;
                    });
                  }
                : null,
            child: SizedBox(
              width: width,
              height: height + 100, // Extra height for the elastic stretch
              child: Center(
                child: CustomPaint(
                  painter: _FluidSliderPainter(
                    percent: percent,
                    isDragging: _isDragging,
                    dragYOffset: _dragYOffset,
                    trackColor: widget.trackColor,
                    thumbColor: widget.thumbColor,
                  ),
                  size: Size(width, height),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FluidSliderPainter extends CustomPainter {
  final double percent;
  final bool isDragging;
  final double dragYOffset;
  final Color trackColor;
  final Color thumbColor;

  _FluidSliderPainter({
    required this.percent,
    required this.isDragging,
    required this.dragYOffset,
    required this.trackColor,
    required this.thumbColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double trackHeight = 10.0;
    final double thumbRadius = 15.0;
    final double centerX = percent * size.width;
    final double centerY = size.height / 2;

    // Draw base track
    final RRect trackRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(size.width / 2, centerY),
        width: size.width,
        height: trackHeight,
      ),
      Radius.circular(trackHeight / 2),
    );
    canvas.drawRRect(
      trackRect,
      Paint()..color = trackColor.withValues(alpha: 0.3),
    );

    // Draw filled track
    final RRect filledTrackRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(
        0,
        centerY - (trackHeight / 2),
        centerX,
        centerY + (trackHeight / 2),
      ),
      Radius.circular(trackHeight / 2),
    );
    canvas.drawRRect(filledTrackRect, Paint()..color = thumbColor);

    // Draw the fluid thumb
    final Paint thumbPaint = Paint()..color = thumbColor;

    if (isDragging && dragYOffset != 0) {
      // The thumb is being dragged vertically, draw a liquid droplet connecting to the track
      final Path path = Path();

      // Calculate drop position
      final double dropY = centerY + dragYOffset;
      final double controlY =
          centerY + (dragYOffset * 0.5); // Midway point for bezier

      // Base of the droplet on the track
      path.moveTo(centerX - thumbRadius, centerY);

      // Curve down to the droplet point
      path.quadraticBezierTo(
        centerX - (thumbRadius * 0.5),
        controlY, // Control point
        centerX - (thumbRadius * 0.8),
        dropY, // End point (left side of drop)
      );

      // Bottom rounded part of the droplet
      path.arcToPoint(
        Offset(centerX + (thumbRadius * 0.8), dropY),
        radius: Radius.circular(thumbRadius),
        clockwise: dragYOffset > 0 ? false : true,
      );

      // Curve back up to the track
      path.quadraticBezierTo(
        centerX + (thumbRadius * 0.5),
        controlY, // Control point
        centerX + thumbRadius,
        centerY, // End point
      );

      canvas.drawPath(path, thumbPaint);

      // Also draw the actual thumb circle at the drop point
      canvas.drawCircle(Offset(centerX, dropY), thumbRadius, thumbPaint);
    } else {
      // Standard circular thumb
      canvas.drawCircle(Offset(centerX, centerY), thumbRadius, thumbPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _FluidSliderPainter oldDelegate) {
    return oldDelegate.percent != percent ||
        oldDelegate.isDragging != isDragging ||
        oldDelegate.dragYOffset != dragYOffset ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.thumbColor != thumbColor;
  }
}
