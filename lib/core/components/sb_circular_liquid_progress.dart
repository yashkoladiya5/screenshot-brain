import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A circular liquid-fill progress indicator: [progress] (0.0-1.0, clamped;
/// NaN falls back to 0) fills a circle of [size] with [waveColor] water
/// whose surface rolls on a 2 s loop — a lighter back wave and a solid front
/// wave, phase-shifted for depth.
///
/// The circle carries a tinted border and glow; at 100% the fill is a solid
/// rect and at 0% nothing is drawn. Under reduced motion the waves freeze at
/// their mid-loop phase. Screen readers hear "Progress" with the rounded
/// percentage as its value.
class SbCircularLiquidProgress extends StatefulWidget {
  /// Fill fraction from 0.0 to 1.0; clamped, NaN renders as 0.
  final double progress;

  /// Diameter of the circle; defaults to 150.
  final double size;

  /// Color of the water and border glow; defaults to cyan.
  final Color waveColor;

  /// Color of the empty circle backdrop; defaults to black12.
  final Color backgroundColor;

  const SbCircularLiquidProgress({
    super.key,
    required this.progress,
    this.size = 150.0,
    this.waveColor = Colors.cyan,
    this.backgroundColor = Colors.black12,
  });

  @override
  State<SbCircularLiquidProgress> createState() =>
      _SbCircularLiquidProgressState();
}

class _SbCircularLiquidProgressState extends State<SbCircularLiquidProgress>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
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
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size.isFinite && widget.size > 0 ? widget.size : 0.0;
    final progress = widget.progress.isFinite
        ? widget.progress.clamp(0.0, 1.0)
        : 0.0;
    return Semantics(
      label: 'Progress',
      value: '${(progress * 100).round()}%',
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: widget.backgroundColor,
          border: Border.all(
            color: widget.waveColor.withValues(alpha: 0.5),
            width: 3,
          ),
          boxShadow: [
            BoxShadow(
              color: widget.waveColor.withValues(alpha: 0.2),
              blurRadius: 10,
              spreadRadius: 2,
            ),
          ],
        ),
        child: ClipOval(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return CustomPaint(
                painter: _LiquidPainter(
                  animationValue: _controller.value,
                  progress: progress,
                  color: widget.waveColor,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LiquidPainter extends CustomPainter {
  final double animationValue;
  final double progress;
  final Color color;

  _LiquidPainter({
    required this.animationValue,
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final safeProgress = progress.isFinite ? progress.clamp(0.0, 1.0) : 0.0;
    final double fillY = size.height - (size.height * safeProgress);

    final backPaint = Paint()
      ..color = color.withValues(alpha: 0.4)
      ..style = PaintingStyle.fill;
    _drawWave(
      canvas,
      size,
      backPaint,
      animationValue * 2 * math.pi,
      8.0,
      fillY,
    );

    final frontPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    _drawWave(
      canvas,
      size,
      frontPaint,
      (animationValue + 0.3) * 2 * math.pi,
      12.0,
      fillY + 2,
    );
  }

  void _drawWave(
    Canvas canvas,
    Size size,
    Paint paint,
    double phase,
    double amplitude,
    double fillY,
  ) {
    if (progress <= 0) return;
    if (progress >= 1) {
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);
      return;
    }

    final path = Path();
    path.moveTo(0, size.height);
    path.lineTo(0, fillY);

    // x = 0 is sampled even when the ring has no width, and 0/0 NaN put a
    // non-finite y on the wave the canvas then refused to draw.
    final double waveSpan = size.width <= 0 ? 1.0 : size.width;
    for (double x = 0; x <= size.width; x++) {
      final double normalizedX = (x / waveSpan) * 2 * math.pi;
      final double y = fillY + math.sin(normalizedX + phase) * amplitude;
      path.lineTo(x, y);
    }

    path.lineTo(size.width, size.height);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _LiquidPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.progress != progress ||
        oldDelegate.color != color;
  }
}
