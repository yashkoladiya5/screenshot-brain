import 'package:flutter/material.dart';

/// An elastic slider: dragging horizontally moves the thumb and updates
/// [value] proportionally to the track width, while dragging vertically
/// stretches the connecting line like a rubber band (damped by half and
/// clamped to ±40 px). On release the line springs back over 500 ms with an
/// elastic curve, or snaps instantly under reduced motion.
///
/// [min] must be less than [max] (asserted); the value is clamped into range
/// and a NaN value is treated as [min]. The track is a fixed 100 px tall hit
/// area; [activeColor] fills the left side and [inactiveColor] the right.
/// Announced as a slider with the value as a percentage of the range, and
/// adjustable through semantic increase/decrease actions in 5% steps
/// (range/20), each rounded to a whole percent.
class SbElasticSlider extends StatefulWidget {
  /// Current value; clamped into [min, max] and reported on drag.
  final double value;

  /// Called with the new clamped value as the thumb is dragged or nudged.
  final ValueChanged<double> onChanged;

  /// Lower bound of the range; defaults to 0.
  final double min;

  /// Upper bound of the range; defaults to 100 and must exceed [min].
  final double max;

  /// Color of the filled left track and thumb border; defaults to blue
  /// accent.
  final Color activeColor;

  /// Color of the unfilled right track; defaults to black12.
  final Color inactiveColor;

  /// Accessibility label; defaults to `Slider`.
  final String? semanticLabel;

  const SbElasticSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0.0,
    this.max = 100.0,
    this.activeColor = Colors.blueAccent,
    this.inactiveColor = Colors.black12,
    this.semanticLabel,
  }) : assert(max > min, 'max must be greater than min');

  @override
  State<SbElasticSlider> createState() => _SbElasticSliderState();
}

class _SbElasticSliderState extends State<SbElasticSlider>
    with SingleTickerProviderStateMixin {
  late AnimationController _springController;
  late Animation<double> _springAnimation;
  bool _reduceMotion = false;

  double _dragYOffset = 0.0;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _springController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    // Arm the spring before the first pan ends so the controller listener
    // can never read an uninitialized animation.
    _springAnimation = Tween<double>(begin: 0.0, end: 0.0).animate(
      CurvedAnimation(parent: _springController, curve: Curves.elasticOut),
    );

    _springController.addListener(() {
      setState(() {
        _dragYOffset = _springAnimation.value;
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

  void _onPanStart(DragStartDetails details) {
    setState(() {
      _isDragging = true;
      _dragYOffset = 0.0;
    });
    _springController.stop();
  }

  void _onPanUpdate(DragUpdateDetails details, double maxWidth) {
    // Calculate new value based on X movement
    final double dx = details.delta.dx;
    final valueRange = widget.max - widget.min;
    if (!maxWidth.isFinite || maxWidth <= 0) return;
    if (!valueRange.isFinite || valueRange <= 0) return;
    if (!widget.value.isFinite || !dx.isFinite) return;
    final double valuePerPixel = valueRange / maxWidth;

    double newValue = widget.value + (dx * valuePerPixel);
    newValue = newValue.clamp(widget.min, widget.max);

    // Calculate Y stretching (rubber band effect)
    // The faster/harder you pull up or down, the more the line bends
    setState(() {
      // Add Y delta to offset, but dampen it so it doesn't stretch infinitely
      _dragYOffset += details.delta.dy * 0.5;
      // Clamp the stretch to max 40 pixels up or down
      _dragYOffset = _dragYOffset.clamp(-40.0, 40.0);
    });

    if (newValue != widget.value) {
      widget.onChanged(newValue);
    }
  }

  void _onPanEnd(DragEndDetails details) {
    setState(() {
      _isDragging = false;
    });

    // Reduced motion settles the rubber band instantly instead of bouncing.
    if (_reduceMotion) {
      setState(() {
        _dragYOffset = 0.0;
      });
      return;
    }

    // Snap back to zero Y offset with an elastic bounce
    _springAnimation = Tween<double>(begin: _dragYOffset, end: 0.0).animate(
      CurvedAnimation(parent: _springController, curve: Curves.elasticOut),
    );
    _springController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        final double lower = widget.min < widget.max ? widget.min : widget.max;
        final double upper = widget.min < widget.max ? widget.max : widget.min;
        final double safeValue = widget.value.isFinite
            ? widget.value.clamp(lower, upper)
            : lower;
        final double range = upper - lower;
        final double normalizedValue = range <= 0
            ? 0.0
            : ((safeValue - lower) / range).clamp(0.0, 1.0);
        final double thumbX = width * normalizedValue;

        final step = range <= 0 ? 0.0 : range / 20;
        final increasedPercent = range <= 0
            ? 0
            : (((safeValue + step).clamp(lower, upper) - lower) / range * 100)
                  .round();
        final decreasedPercent = range <= 0
            ? 0
            : (((safeValue - step).clamp(lower, upper) - lower) / range * 100)
                  .round();
        return Semantics(
          slider: true,
          label: widget.semanticLabel ?? 'Slider',
          value: '${(normalizedValue * 100).round()}%',
          increasedValue: '$increasedPercent%',
          decreasedValue: '$decreasedPercent%',
          onIncrease: range <= 0 || safeValue >= upper
              ? null
              : () => widget.onChanged((safeValue + step).clamp(lower, upper)),
          onDecrease: range <= 0 || safeValue <= lower
              ? null
              : () => widget.onChanged((safeValue - step).clamp(lower, upper)),
          child: GestureDetector(
            onPanStart: _onPanStart,
            onPanUpdate: (details) => _onPanUpdate(details, width),
            onPanEnd: _onPanEnd,
            child: Container(
              color: Colors.transparent, // Expand hit area
              height: 100, // Fixed height to allow for vertical stretching
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // The elastic line
                  CustomPaint(
                    size: Size(width, 100),
                    painter: _ElasticLinePainter(
                      thumbX: thumbX,
                      thumbYOffset: _dragYOffset,
                      activeColor: widget.activeColor,
                      inactiveColor: widget.inactiveColor,
                    ),
                  ),

                  // The Thumb
                  Positioned(
                    left: thumbX - 12, // 12 is half of thumb width (24)
                    top:
                        50 +
                        _dragYOffset -
                        12, // 50 is center of the 100 height container
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: widget.activeColor.withValues(alpha: 0.4),
                            blurRadius: 8,
                            spreadRadius: _isDragging ? 4 : 1,
                          ),
                        ],
                        border: Border.all(color: widget.activeColor, width: 3),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ElasticLinePainter extends CustomPainter {
  final double thumbX;
  final double thumbYOffset;
  final Color activeColor;
  final Color inactiveColor;

  _ElasticLinePainter({
    required this.thumbX,
    required this.thumbYOffset,
    required this.activeColor,
    required this.inactiveColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double centerY = size.height / 2;

    // Active track (left side)
    final activePaint = Paint()
      ..color = activeColor
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final activePath = Path();
    activePath.moveTo(0, centerY);

    // Draw bezier curve to the thumb position
    if (thumbYOffset != 0) {
      activePath.quadraticBezierTo(
        thumbX / 2,
        centerY, // Control point
        thumbX,
        centerY + thumbYOffset, // End point (thumb)
      );
    } else {
      activePath.lineTo(thumbX, centerY);
    }
    canvas.drawPath(activePath, activePaint);

    // Inactive track (right side)
    final inactivePaint = Paint()
      ..color = inactiveColor
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final inactivePath = Path();
    inactivePath.moveTo(thumbX, centerY + thumbYOffset);

    if (thumbYOffset != 0) {
      inactivePath.quadraticBezierTo(
        thumbX + (size.width - thumbX) / 2,
        centerY, // Control point
        size.width,
        centerY, // End point
      );
    } else {
      inactivePath.lineTo(size.width, centerY);
    }
    canvas.drawPath(inactivePath, inactivePaint);
  }

  @override
  bool shouldRepaint(covariant _ElasticLinePainter oldDelegate) {
    return oldDelegate.thumbX != thumbX ||
        oldDelegate.thumbYOffset != thumbYOffset ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.inactiveColor != inactiveColor;
  }
}
