import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A wavy progress bar: a rounded [backgroundColor] track filled to
/// [progress] (clamped 0-1, NaN renders as 0) by a [waveColor] wave whose
/// crest ripples on a 1.5 s loop, clipped to the bar's rounded corners.
///
/// The bar is [width] by [height] (non-finite or non-positive values render
/// as zero) with fully rounded ends. Under reduced motion the wave freezes
/// at its mid-cycle. Announced to screen readers as "NN% complete" with the
/// rounded percentage as its value.
class SbWavyProgressBar extends StatefulWidget {
  /// Fill fraction from 0.0 to 1.0; clamped, NaN renders as 0.
  final double progress;

  /// Width of the bar; defaults to the incoming width constraint.
  final double width;

  /// Height of the bar; defaults to 30 and sets the corner radius.
  final double height;

  /// Fill color of the empty track; defaults to light grey.
  final Color backgroundColor;

  /// Color of the wavy fill; defaults to green.
  final Color waveColor;

  const SbWavyProgressBar({
    super.key,
    required this.progress,
    this.width = double.infinity,
    this.height = 30.0,
    this.backgroundColor = const Color(0xFFE0E0E0),
    this.waveColor = const Color(0xFF4CAF50),
  });

  @override
  State<SbWavyProgressBar> createState() => _SbWavyProgressBarState();
}

class _SbWavyProgressBarState extends State<SbWavyProgressBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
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
    final width = widget.width.isFinite && widget.width > 0
        ? widget.width
        : 0.0;
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    final progress = widget.progress.isFinite
        ? widget.progress.clamp(0.0, 1.0)
        : 0.0;
    return Semantics(
      label: '${(progress * 100).round()}% complete',
      value: '${(progress * 100).round()}%',
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: widget.backgroundColor,
          borderRadius: BorderRadius.circular(height / 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return CustomPaint(
              painter: _WavePainter(
                progress: progress,
                animationValue: _controller.value,
                waveColor: widget.waveColor,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  final double progress;
  final double animationValue;
  final Color waveColor;

  _WavePainter({
    required this.progress,
    required this.animationValue,
    required this.waveColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final paint = Paint()
      ..color = waveColor
      ..style = PaintingStyle.fill;

    final path = Path();

    // The width of the filled portion
    final fillWidth = size.width * progress;

    // If progress is 0, don't draw anything
    if (fillWidth <= 0) return;

    path.moveTo(0, size.height); // Start bottom left
    path.lineTo(0, 0); // Up to top left

    // Draw the top edge, waving. Step wider bars by two pixels: the wave is
    // smooth enough and it halves the per-frame path work.
    final step = size.width > 600 ? 2.0 : 1.0;
    for (double i = 0; i <= fillWidth; i += step) {
      // The wave height is small relative to the bar
      final waveHeight = size.height * 0.15;
      // We use sin wave moving backwards (animationValue * 2pi)
      final waveY =
          math.sin(
            (i / size.width * 4 * math.pi) - (animationValue * 2 * math.pi),
          ) *
          waveHeight;
      // We offset by waveHeight so it doesn't clip top edge, or just center it
      path.lineTo(i, waveHeight + waveY);
    }

    path.lineTo(
      fillWidth,
      size.height,
    ); // Down to bottom right of filled section
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.animationValue != animationValue ||
        oldDelegate.waveColor != waveColor;
  }
}
