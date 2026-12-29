import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A circular "water fill" progress indicator: a circle whose fill level
/// tracks [progress] with an animated wave surface sloshing inside it.
///
/// The widget is announced to screen readers as "N% complete". [progress]
/// is clamped to `0..1` (non-finite falls back to `0` — the constructor
/// assert alone disappears in release builds) and a non-finite or
/// non-positive [size] collapses the circle. Under reduced motion the wave
/// freezes at its midpoint.
class SbWaveProgress extends StatefulWidget {
  /// The circle's width and height; defaults to `100`.
  final double size;

  /// The fill level in `0.0..1.0`.
  final double progress;

  /// The wave and border color; defaults to `colorScheme.primary`.
  final Color? color;

  /// The empty circle's background; defaults to
  /// `colorScheme.surfaceContainerHighest`.
  final Color? backgroundColor;

  const SbWaveProgress({
    super.key,
    this.size = 100.0,
    required this.progress,
    this.color,
    this.backgroundColor,
  }) : assert(progress >= 0.0 && progress <= 1.0);

  @override
  State<SbWaveProgress> createState() => _SbWaveProgressState();
}

class _SbWaveProgressState extends State<SbWaveProgress>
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
    final theme = Theme.of(context);
    final waveColor = widget.color ?? theme.colorScheme.primary;
    final bgColor =
        widget.backgroundColor ?? theme.colorScheme.surfaceContainerHighest;
    final safeProgress = widget.progress.isFinite
        ? widget.progress.clamp(0.0, 1.0)
        : 0.0;
    final percent = (safeProgress * 100).round();
    final size = widget.size.isFinite && widget.size > 0 ? widget.size : 0.0;

    return Semantics(
      label: '$percent% complete',
      value: '$percent%',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: bgColor,
          border: Border.all(
            color: waveColor.withValues(alpha: 0.3),
            width: 4.0,
          ),
        ),
        child: ClipOval(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return CustomPaint(
                painter: _WavePainter(
                  progress: safeProgress,
                  animationValue: _controller.value,
                  color: waveColor,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  final double progress;
  final double animationValue;
  final Color color;

  _WavePainter({
    required this.progress,
    required this.animationValue,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress == 0.0 || size.width <= 0 || size.height <= 0) return;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    if (progress == 1.0) {
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);
      return;
    }

    final path = Path();
    final waveHeight = size.height * 0.05;
    final baseHeight = size.height * (1.0 - progress);

    path.moveTo(0, size.height);
    path.lineTo(0, baseHeight);

    for (double i = 0.0; i < size.width; i++) {
      // Create two sine waves offset slightly and combine them for a more organic look
      final wave1 = math.sin(
        (i / size.width * 2 * math.pi) + (animationValue * 2 * math.pi),
      );
      final wave2 = math.cos(
        (i / size.width * math.pi) + (animationValue * 2 * math.pi),
      );

      path.lineTo(i, baseHeight + (wave1 + wave2) * waveHeight);
    }

    path.lineTo(size.width, size.height);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.animationValue != animationValue ||
        oldDelegate.color != color;
  }
}
