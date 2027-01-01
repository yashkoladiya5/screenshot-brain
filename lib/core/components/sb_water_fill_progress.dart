import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A circular water-fill progress indicator: [progress] (asserted 0-1 and
/// clamped at build, NaN renders as 0) fills a [size]-diameter circle with
/// two overlapping [waterColor] sine waves that ripple on a 2 s loop, the
/// fill level mapped top-down, and prints the rounded percentage in the
/// centre.
///
/// The circle sits on [backgroundColor] with a [waterColor] glow, clips its
/// waves and uses [textStyle] (default bold white headline medium). Under
/// reduced motion the waves freeze at their midpoint. Non-finite or
/// non-positive [size] renders as zero. There is no semantics wrapper — the
/// percentage text is the accessible content.
class SbWaterFillProgress extends StatefulWidget {
  /// Fill fraction from 0.0 to 1.0; must be in range.
  final double progress;

  /// Diameter of the circle; defaults to 150.
  final double size;

  /// Color of the liquid, wave crests and glow; defaults to cyan accent.
  final Color waterColor;

  /// Fill color of the circle behind the water; defaults to near-black.
  final Color backgroundColor;

  /// Style of the percentage text; null uses bold white headline medium.
  final TextStyle? textStyle;

  const SbWaterFillProgress({
    super.key,
    required this.progress,
    this.size = 150.0,
    this.waterColor = Colors.cyanAccent,
    this.backgroundColor = const Color(0xFF1E1E1E),
    this.textStyle,
  }) : assert(progress >= 0.0 && progress <= 1.0);

  @override
  State<SbWaterFillProgress> createState() => _SbWaterFillProgressState();
}

class _SbWaterFillProgressState extends State<SbWaterFillProgress>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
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
    final theme = Theme.of(context);
    final style =
        widget.textStyle ??
        theme.textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.bold,
          color: Colors.white,
        );
    // The label used to clamp progress while the painter received the raw
    // value, so 120% drew a wave above the circle beside a "100%" label.
    final value = widget.progress.isFinite
        ? widget.progress.clamp(0.0, 1.0)
        : 0.0;
    final size = widget.size.isFinite && widget.size > 0 ? widget.size : 0.0;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: widget.backgroundColor,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: widget.waterColor.withValues(alpha: 0.3),
            blurRadius: 15,
            spreadRadius: 2,
          ),
        ],
      ),
      child: ClipOval(
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Water Waves
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return CustomPaint(
                  painter: _WaterWavePainter(
                    progress: value,
                    animationValue: _controller.value,
                    color: widget.waterColor,
                  ),
                  size: Size(size, size),
                );
              },
            ),

            // Percentage Text
            Text(
              // toInt() truncates, so a 0.29 fill printed 28% beside a bar
              // drawn at 29%, and an out-of-range progress printed 120%.
              '${(value * 100).round()}%',
              style: style,
            ),
          ],
        ),
      ),
    );
  }
}

class _WaterWavePainter extends CustomPainter {
  final double progress;
  final double animationValue;
  final Color color;

  _WaterWavePainter({
    required this.progress,
    required this.animationValue,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    // We will draw two overlapping sine waves to simulate liquid

    // Wave parameters
    final double waveHeight = 10.0;

    // Map progress (0-1) to Y coordinate (height -> 0)
    final double fillY = size.height - (progress * size.height);

    // Draw back wave (lighter, moving slower, offset phase)
    _drawWave(
      canvas: canvas,
      size: size,
      fillY: fillY,
      waveHeight: waveHeight * 1.2,
      phase: (animationValue * 2 * math.pi) + math.pi, // Offset by Pi
      frequency: 1.5,
      color: color.withValues(alpha: 0.5),
    );

    // Draw front wave (solid, moving faster)
    _drawWave(
      canvas: canvas,
      size: size,
      fillY: fillY,
      waveHeight: waveHeight,
      phase: (animationValue * 2 * math.pi * 1.5), // Moves 1.5x faster
      frequency: 2.0,
      color: color,
    );
  }

  void _drawWave({
    required Canvas canvas,
    required Size size,
    required double fillY,
    required double waveHeight,
    required double phase,
    required double frequency,
    required Color color,
  }) {
    final Path path = Path();

    // Start at bottom left
    path.moveTo(0, size.height);
    // Line to start of wave on the left edge
    path.lineTo(0, fillY);

    // The loop runs its first sample at x = 0 even for a zero-width box, and
    // 0/0 is NaN - which the filled path then carried into drawPath.
    final double waveSpan = size.width <= 0 ? 1.0 : size.width;

    // Draw the sine wave across the width
    for (double x = 0; x <= size.width; x++) {
      // Normalize X to 0-1, multiply by frequency * 2Pi to get full sine cycles
      final double normalizedX = (x / waveSpan) * frequency * 2 * math.pi;

      // Calculate Y using sine function
      // Y = BaseHeight + Sin(X + Phase) * Amplitude
      final double y = fillY + math.sin(normalizedX + phase) * waveHeight;

      path.lineTo(x, y);
    }

    // Close the path to bottom right and back to bottom left
    path.lineTo(size.width, size.height);
    path.close();

    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _WaterWavePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.animationValue != animationValue ||
        oldDelegate.color != color;
  }
}
