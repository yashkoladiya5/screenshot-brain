import 'dart:async';
import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A liquid-in-glass slider: tapping or dragging horizontally sets the fill
/// level (0.0-1.0) and reports it through [onChanged], while the liquid
/// surface ripples on a 2 s loop and "sloshes" — rising with drag speed —
/// settling back after release.
///
/// The rounded tube is painted in [emptyColor] with a glossy reflection and
/// a soft inner shadow, with the percentage (rounded) centered in bold white.
/// [initialValue] seeds the level (clamped 0-1; NaN falls back to 0.5) and
/// re-applies when changed; a non-positive width divides by 1 instead of 0.
/// Under reduced motion the surface wave freezes while the fill still tracks
/// the finger. Screen readers hear a "Fill level" slider with the rounded
/// percentage, adjustable in 5% steps.
class SbLiquidFillSlider extends StatefulWidget {
  /// Width of the tube; defaults to 300.
  final double width;

  /// Height of the tube; defaults to 60 and sets the corner radius.
  final double height;

  /// Color of the liquid fill; defaults to blue.
  final Color liquidColor;

  /// Color of the empty tube; defaults to dark blue-grey.
  final Color emptyColor;

  /// Called with the new 0.0-1.0 level while dragging and on semantic
  /// nudges.
  final ValueChanged<double>? onChanged;

  /// Initial fill level from 0.0 to 1.0; defaults to 0.5.
  final double initialValue;

  const SbLiquidFillSlider({
    super.key,
    this.width = 300.0,
    this.height = 60.0,
    this.liquidColor = const Color(0xFF00B0FF),
    this.emptyColor = const Color(0xFF263238),
    this.onChanged,
    this.initialValue = 0.5,
  });

  @override
  State<SbLiquidFillSlider> createState() => _SbLiquidFillSliderState();
}

class _SbLiquidFillSliderState extends State<SbLiquidFillSlider>
    with SingleTickerProviderStateMixin {
  late AnimationController _waveController;
  bool _reduceMotion = false;

  double _value = 0.5; // 0.0 to 1.0
  double _dragVelocity = 0.0;
  Offset? _lastDragPos;
  Timer? _sloshTimer;

  @override
  void initState() {
    super.initState();
    _value = widget.initialValue.isFinite
        ? widget.initialValue.clamp(0.0, 1.0)
        : 0.5;

    // This drives the continuous sine wave animation of the liquid surface
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      // The fill level tracks the finger; only the surface wave is frozen.
      _waveController
        ..stop()
        ..value = 0.5;
    } else if (!_waveController.isAnimating) {
      _waveController.repeat();
    }
  }

  @override
  void dispose() {
    _sloshTimer?.cancel();
    _waveController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant SbLiquidFillSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialValue != oldWidget.initialValue) {
      _value = widget.initialValue.isFinite
          ? widget.initialValue.clamp(0.0, 1.0)
          : 0.5;
    }
  }

  void _updateValueFromPosition(Offset localPosition) {
    // A zero width made this 0/0, and clamp passes NaN straight through,
    // so the fill level was set to NaN instead of clamping to a number.
    final trackWidth = widget.width.isFinite && widget.width > 0
        ? widget.width
        : 1.0;
    final nextValue = (localPosition.dx / trackWidth).clamp(0.0, 1.0);
    setState(() {
      _value = nextValue;

      if (_lastDragPos != null) {
        final double dx = localPosition.dx - _lastDragPos!.dx;
        // The faster we drag, the more the liquid "sloshes" (higher amplitude)
        _dragVelocity = (_dragVelocity * 0.8) + (dx * 0.2);
      }

      _lastDragPos = localPosition;
    });
    // Notify outside setState so a parent rebuild cannot re-enter this
    // widget's state update while the frame is being built.
    widget.onChanged?.call(nextValue);
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.width.isFinite && widget.width > 0
        ? widget.width
        : 0.0;
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    return Semantics(
      slider: true,
      label: 'Fill level',
      value: '${(_value * 100).round()}%',
      increasedValue: '${((_value + 0.05).clamp(0.0, 1.0) * 100).round()}%',
      decreasedValue: '${((_value - 0.05).clamp(0.0, 1.0) * 100).round()}%',
      onIncrease: _value >= 1 ? null : () => _setValue(_value + 0.05),
      onDecrease: _value <= 0 ? null : () => _setValue(_value - 0.05),
      child: GestureDetector(
        onPanDown: (details) {
          _lastDragPos = details.localPosition;
          _updateValueFromPosition(details.localPosition);
        },
        onPanUpdate: (details) {
          _updateValueFromPosition(details.localPosition);
        },
        onPanEnd: (details) {
          _lastDragPos = null;
          // Let the slosh slowly settle back to 0
          _settleSlosh();
        },
        onPanCancel: () {
          _lastDragPos = null;
          _settleSlosh();
        },
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: widget.emptyColor,
            borderRadius: BorderRadius.circular(height / 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(height / 2),
            child: Stack(
              children: [
                // Liquid Fill Background
                AnimatedBuilder(
                  animation: _waveController,
                  builder: (context, child) {
                    // If we aren't dragging, the slosh naturally settles down
                    if (_lastDragPos == null) {
                      _dragVelocity *= 0.95;
                    }

                    return CustomPaint(
                      size: Size(width, height),
                      painter: _LiquidFillPainter(
                        fillPercent: _value,
                        time: _waveController.value,
                        liquidColor: widget.liquidColor,
                        sloshVelocity: _dragVelocity,
                      ),
                    );
                  },
                ),

                // Glossy reflection on the glass tube
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(height / 2),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: 0.4),
                        Colors.white.withValues(alpha: 0.0),
                        Colors.black.withValues(alpha: 0.2),
                      ],
                      stops: const [0.0, 0.4, 1.0],
                    ),
                  ),
                ),

                // Inner shadow: Flutter's BoxShadow has no `inset`, and the
                // opaque tube fill would cover a decoration shadow anyway, so
                // we paint a soft blurred stroke clipped to the inside of the
                // rounded rect — giving the "glass tube" recessed look.
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _InnerShadowPainter(
                        color: Colors.black.withValues(alpha: 0.45),
                        borderRadius: height / 2,
                        blurRadius: 10,
                      ),
                    ),
                  ),
                ),

                // Text readout
                Align(
                  alignment: Alignment.center,
                  child: Text(
                    '${(_value * 100).round()}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                      shadows: [
                        Shadow(
                          color: Colors.black54,
                          blurRadius: 4,
                          offset: Offset(1, 1),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _setValue(double value) {
    final next = value.isFinite ? value.clamp(0.0, 1.0) : _value;
    setState(() {
      _value = next;
    });
    widget.onChanged?.call(next);
  }

  void _settleSlosh() {
    // Bleed off the drag velocity after release. A cancellable periodic
    // timer replaces the old delay loop so disposal (or a new drag) stops
    // it immediately instead of leaving a 16ms timer pending.
    _sloshTimer?.cancel();
    _sloshTimer = Timer.periodic(const Duration(milliseconds: 16), (timer) {
      if (!mounted || _lastDragPos != null) {
        timer.cancel();
        return;
      }
      if (_dragVelocity.abs() <= 0.1) {
        timer.cancel();
        setState(() {
          _dragVelocity = 0.0;
        });
        return;
      }
      setState(() {
        _dragVelocity *= 0.9;
      });
    });
  }
}

// Paints a true inner shadow (Flutter BoxShadow lacks `inset`) by stroking a
// blurred band just inside the rounded-rect border and clipping to the shape.
class _InnerShadowPainter extends CustomPainter {
  final Color color;
  final double borderRadius;
  final double blurRadius;

  _InnerShadowPainter({
    required this.color,
    required this.borderRadius,
    required this.blurRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final RRect outer = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(borderRadius),
    );

    canvas.save();
    canvas.clipRRect(outer);

    // A stroke centered on the border, half inside / half outside; after the
    // clip only the inner half remains, blurred -> soft inner shadow.
    final double stroke = blurRadius;
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, stroke / 2.0);

    canvas.drawRRect(outer.deflate(stroke / 2.0), paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _InnerShadowPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.borderRadius != borderRadius ||
        oldDelegate.blurRadius != blurRadius;
  }
}

class _LiquidFillPainter extends CustomPainter {
  final double fillPercent; // 0.0 to 1.0
  final double time; // 0.0 to 1.0
  final Color liquidColor;
  final double sloshVelocity;

  _LiquidFillPainter({
    required this.fillPercent,
    required this.time,
    required this.liquidColor,
    required this.sloshVelocity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (fillPercent == 0.0 || size.width <= 0 || size.height <= 0) return;

    final double fillWidth = size.width * fillPercent;

    // We draw two overlapping sine waves to create depth in the liquid
    // Back wave (darker, moves faster)
    _drawWave(
      canvas: canvas,
      size: size,
      fillWidth: fillWidth,
      time: time * 1.5,
      color: liquidColor.withValues(alpha: 0.5),
      amplitudeOffset: sloshVelocity * 0.8,
      phaseOffset: math.pi, // Opposite phase
    );

    // Front wave (brighter, normal speed)
    _drawWave(
      canvas: canvas,
      size: size,
      fillWidth: fillWidth,
      time: time,
      color: liquidColor,
      amplitudeOffset: sloshVelocity,
      phaseOffset: 0.0,
    );

    // Draw some bubbles in the liquid
    _drawBubbles(canvas, size, fillWidth);
  }

  void _drawWave({
    required Canvas canvas,
    required Size size,
    required double fillWidth,
    required double time,
    required Color color,
    required double amplitudeOffset,
    required double phaseOffset,
  }) {
    final Paint paint = Paint()..color = color;
    final Path path = Path();

    path.moveTo(0, size.height);
    path.lineTo(0, 0); // Start at top left

    // The wave is drawn along the vertical right edge of the fill
    // If the fill is very small or very large, we flatten the wave so it doesn't break the container
    double edgeDamping = 1.0;
    if (fillPercent < 0.1) edgeDamping = fillPercent / 0.1;
    if (fillPercent > 0.9) edgeDamping = (1.0 - fillPercent) / 0.1;

    // Base amplitude + slosh amplitude based on drag velocity
    final double baseAmplitude = 5.0 * edgeDamping;
    final double dynamicAmplitude = (baseAmplitude + amplitudeOffset).clamp(
      -20.0,
      20.0,
    );

    // Draw the wavy edge from top to bottom. A zero-height track still
    // samples y = 0, so the sine argument was 0/0 NaN and the edge path
    // carried a non-finite point into drawPath.
    final double waveSpan = size.height <= 0 ? 1.0 : size.height;
    for (double y = 0; y <= size.height; y++) {
      // We map Y to a sine wave.
      // time * math.pi * 2 makes it continuously scroll.
      final double wave = math.sin(
        (y / waveSpan * math.pi * 2) + (time * math.pi * 2) + phaseOffset,
      );

      final double x = fillWidth + (wave * dynamicAmplitude);
      path.lineTo(x, y);
    }

    path.lineTo(0, size.height);
    path.close();

    canvas.drawPath(path, paint);
  }

  void _drawBubbles(Canvas canvas, Size size, double fillWidth) {
    // Generate deterministic pseudo-random bubbles based on time
    // This gives the illusion of bubbles rising without tracking state
    final Paint bubblePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final int bubbleCount = (fillPercent * 15).toInt();

    for (int i = 0; i < bubbleCount; i++) {
      // Seed based on bubble index
      final double startX = (i * 47) % fillWidth;

      // Speed varies per bubble
      final double speed = 0.2 + ((i * 13) % 10) / 20.0;

      // Y position moves up over time and wraps around
      final double y =
          size.height - ((time * size.height * speed * 5) % size.height);

      // Small horizontal wobble
      final double wobble = math.sin(time * math.pi * 10 + i) * 2.0;
      final double x = startX + wobble;

      // Only draw if inside the liquid bounds (roughly)
      if (x < fillWidth - 10 && y > 0) {
        final double radius = 1.0 + (i % 4);
        canvas.drawCircle(Offset(x, y), radius, bubblePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LiquidFillPainter oldDelegate) {
    return true; // Always repaint for continuous wave and bubbles
  }
}
