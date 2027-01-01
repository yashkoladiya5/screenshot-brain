import 'package:flutter/material.dart';
import 'dart:math' as math;

/// An animated wave strip: a [color] sine wave filling a box [height] tall
/// and the full available width, looping with period 2000/[speed]
/// milliseconds and oscillating by [amplitude] pixels at [waveFrequency]
/// cycles per width.
///
/// Speed is clamped to 0.01-100 (non-finite falls back to 1) so the period
/// can never be zero or negative, and changing it re-targets the loop;
/// amplitude clamps to 0..height and frequency falls back to 1.5 when
/// non-finite. Under reduced motion the wave freezes mid-cycle. Non-finite
/// or non-positive heights render as zero. The strip is announced as an
/// image labelled "Animated wave".
class SbWaveAnimation extends StatefulWidget {
  /// Height of the strip; defaults to 100.
  final double height;

  /// Color of the wave's fill.
  final Color color;

  /// Relative speed of the wave; defaults to 1.0 and clamps to 0.01-100.
  final double speed;

  /// Wave height in pixels; defaults to 15 and clamps to 0..height.
  final double amplitude;

  /// Number of wave crests across the width; defaults to 1.5.
  final double waveFrequency;

  const SbWaveAnimation({
    super.key,
    this.height = 100.0,
    required this.color,
    this.speed = 1.0,
    this.amplitude = 15.0,
    this.waveFrequency = 1.5,
  });

  @override
  State<SbWaveAnimation> createState() => _SbWaveAnimationState();
}

class _SbWaveAnimationState extends State<SbWaveAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;

  static Duration _durationFor(double speed) {
    final safeSpeed = speed.isFinite ? speed.clamp(0.01, 100.0) : 1.0;
    return Duration(milliseconds: (2000 / safeSpeed).round());
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      // NaN speed survived `math.max` and made `round()` throw.
      duration: _durationFor(widget.speed),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _controller
        ..stop()
        ..value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(SbWaveAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.speed != oldWidget.speed) {
      _controller.duration = _durationFor(widget.speed);
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    final amplitude = widget.amplitude.isFinite
        ? widget.amplitude.clamp(0.0, height)
        : 0.0;
    final frequency = widget.waveFrequency.isFinite
        ? widget.waveFrequency
        : 1.5;
    return Semantics(
      image: true,
      label: 'Animated wave',
      excludeSemantics: true,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return CustomPaint(
              painter: _WavePainter(
                animationValue: _controller.value,
                color: widget.color,
                amplitude: amplitude,
                waveFrequency: frequency,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  final double animationValue;
  final Color color;
  final double amplitude;
  final double waveFrequency;

  _WavePainter({
    required this.animationValue,
    required this.color,
    required this.amplitude,
    required this.waveFrequency,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();

    // Start at bottom left
    path.moveTo(0, size.height);

    // Line to top left (starting point of wave)
    path.lineTo(0, size.height - amplitude);

    // Draw the sine wave across the width. The loop samples x = 0 even for a
    // zero-width box, and 0/0 NaN put a non-finite y on the wave path.
    final double waveSpan = size.width <= 0 ? 1.0 : size.width;
    for (double x = 0; x <= size.width; x++) {
      // Calculate y based on sine function
      // (x / size.width) normalizes x from 0 to 1
      // waveFrequency determines how many full waves fit in the width
      // animationValue shifts the phase for animation
      final double normalizedX = x / waveSpan;
      final double phaseShift = animationValue * math.pi * 2;

      final double y =
          size.height -
          amplitude -
          (math.sin((normalizedX * math.pi * 2 * waveFrequency) + phaseShift) *
              amplitude);

      path.lineTo(x, y);
    }

    // Line to bottom right
    path.lineTo(size.width, size.height);

    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.color != color ||
        oldDelegate.amplitude != amplitude ||
        oldDelegate.waveFrequency != waveFrequency;
  }
}
