import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A circular liquid-fill progress indicator: [progress] (clamped 0-1, NaN
/// renders as 0) fills a circle of [size] with [liquidColor] whose surface
/// ripples on a 2 s loop, with the percentage (rounded, not truncated)
/// printed in the centre over a shadowed white text.
///
/// The circle is drawn in [backgroundColor] with a [borderColor] ring of
/// [borderWidth] (clamped to half the size and to zero when non-finite or
/// non-positive). Under reduced motion the ripples freeze mid-cycle.
/// Screen readers hear "Progress" with the rounded percentage as its value.
class SbLiquidCircularProgress extends StatefulWidget {
  /// Fill fraction from 0.0 to 1.0; clamped, NaN renders as 0.
  final double progress;

  /// Diameter of the circle; defaults to 150.
  final double size;

  /// Fill of the empty circle; defaults to light grey.
  final Color backgroundColor;

  /// Color of the liquid fill; defaults to blue.
  final Color liquidColor;

  /// Color of the outer ring; defaults to a deeper blue.
  final Color borderColor;

  /// Thickness of the outer ring; defaults to 4 and is clamped to half the
  /// diameter.
  final double borderWidth;

  const SbLiquidCircularProgress({
    super.key,
    required this.progress,
    this.size = 150.0,
    this.backgroundColor = const Color(0xFFE0E0E0),
    this.liquidColor = const Color(0xFF3498DB),
    this.borderColor = const Color(0xFF2980B9),
    this.borderWidth = 4.0,
  });

  @override
  State<SbLiquidCircularProgress> createState() =>
      _SbLiquidCircularProgressState();
}

class _SbLiquidCircularProgressState extends State<SbLiquidCircularProgress>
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
    final borderWidth = widget.borderWidth.isFinite && widget.borderWidth > 0
        ? widget.borderWidth.clamp(0.0, size / 2)
        : 0.0;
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
          border: Border.all(color: widget.borderColor, width: borderWidth),
        ),
        // Clip to circle so the liquid doesn't spill out of the bounds
        clipBehavior: Clip.antiAlias,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // The Liquid Wave
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return CustomPaint(
                  size: Size(size, size),
                  painter: _LiquidCirclePainter(
                    progress: progress,
                    animationValue: _controller.value,
                    liquidColor: widget.liquidColor,
                  ),
                );
              },
            ),

            // The text overlay indicating percentage
            Text(
              // Rounds rather than truncates: 0.29 of fill printed 28 percent
              // while the liquid level it labels was drawn at 29.
              '${(progress * 100).round()}%',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                shadows: [
                  Shadow(
                    color: Colors.black45,
                    blurRadius: 4,
                    offset: Offset(1, 1),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LiquidCirclePainter extends CustomPainter {
  final double progress;
  final double animationValue;
  final Color liquidColor;

  _LiquidCirclePainter({
    required this.progress,
    required this.animationValue,
    required this.liquidColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final paint = Paint()
      ..color = liquidColor
      ..style = PaintingStyle.fill;

    // Y coordinate of the water level (0 is top, size.height is bottom)
    // So if progress is 1.0, water level is 0. If progress is 0.0, water level is size.height.
    final waterLevel = size.height - (size.height * progress);

    // If empty, draw nothing
    if (progress <= 0.0) return;

    // If completely full, just draw a rect (which will be clipped to circle by parent)
    if (progress >= 1.0) {
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);
      return;
    }

    final path = Path();

    // Start at bottom left of the water level
    path.moveTo(0, size.height);
    path.lineTo(0, waterLevel);

    // Draw the wavy top. A zero-width ring still samples i = 0, so both sine
    // arguments were 0/0 NaN and the water path could not be drawn.
    final double waveSpan = size.width <= 0 ? 1.0 : size.width;
    for (double i = 0; i <= size.width; i++) {
      // The wave height
      final waveHeight = size.height * 0.05;

      // Calculate two sine waves and combine them for a more organic sloshing effect
      // Wave 1
      final wave1 =
          math.sin(
            (i / waveSpan * 2 * math.pi) + (animationValue * 2 * math.pi),
          ) *
          waveHeight;
      // Wave 2 (faster, different phase)
      final wave2 =
          math.cos(
            (i / waveSpan * 3 * math.pi) + (animationValue * 4 * math.pi),
          ) *
          (waveHeight * 0.5);

      path.lineTo(i, waterLevel + wave1 + wave2);
    }

    // Finish path at bottom right
    path.lineTo(size.width, size.height);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _LiquidCirclePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.animationValue != animationValue ||
        oldDelegate.liquidColor != liquidColor;
  }
}
