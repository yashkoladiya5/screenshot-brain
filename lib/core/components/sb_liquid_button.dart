import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A liquid-filled button: [text] in bold white sits inside a
/// [baseColor]-filled, fully rounded pill while two translucent
/// [liquidColor] sine waves slosh behind it, drifting on a 4 s loop.
///
/// Tapping invokes [onPressed]; the pill clips its waves to the shape and
/// negative [width]/[height] values clamp to zero. Under reduced motion the
/// waves freeze mid-cycle. Screen readers see a button labelled [text].
class SbLiquidButton extends StatefulWidget {
  /// Invoked when the button is tapped.
  final VoidCallback onPressed;

  /// Bold white label centered in the pill.
  final String text;

  /// Fill color behind the waves; defaults to blue.
  final Color baseColor;

  /// Color of the sloshing waves; defaults to light blue accent.
  final Color liquidColor;

  /// Width of the button; defaults to 200.
  final double width;

  /// Height of the button; defaults to 60 and sets the corner radius.
  final double height;

  const SbLiquidButton({
    super.key,
    required this.onPressed,
    required this.text,
    this.baseColor = Colors.blue,
    this.liquidColor = Colors.lightBlueAccent,
    this.width = 200.0,
    this.height = 60.0,
  });

  @override
  State<SbLiquidButton> createState() => _SbLiquidButtonState();
}

class _SbLiquidButtonState extends State<SbLiquidButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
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
    // Negative sizes assert inside SizedBox; clamp so a responsive caller
    // cannot crash the button while it animates.
    final width = widget.width < 0 ? 0.0 : widget.width;
    final height = widget.height < 0 ? 0.0 : widget.height;
    return Semantics(
      button: true,
      label: widget.text,
      onTap: widget.onPressed,
      child: GestureDetector(
        onTap: widget.onPressed,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(height / 2),
          child: SizedBox(
            width: width,
            height: height,
            child: Stack(
              children: [
                // Background
                Container(color: widget.baseColor),

                // Animated Liquid waves
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    return CustomPaint(
                      painter: _LiquidWavePainter(
                        progress: _controller.value,
                        color: widget.liquidColor,
                      ),
                      // The sanitized dimensions, not the raw widget ones:
                      // a negative size here disagreed with the SizedBox and
                      // handed the painter a negative canvas.
                      size: Size(width, height),
                    );
                  },
                ),

                // Text
                Center(
                  child: Text(
                    widget.text,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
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
}

class _LiquidWavePainter extends CustomPainter {
  final double progress;
  final Color color;

  _LiquidWavePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.5)
      ..style = PaintingStyle.fill;

    // Draw two waves overlapping
    _drawWave(
      canvas,
      size,
      paint,
      progress * 2 * math.pi,
      10.0,
      size.height * 0.4,
    );

    final solidPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    _drawWave(
      canvas,
      size,
      solidPaint,
      (progress + 0.5) * 2 * math.pi,
      8.0,
      size.height * 0.5,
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
    final path = Path();
    path.moveTo(0, size.height);
    path.lineTo(0, fillY);

    // x = 0 is sampled even when the button has no width, and 0/0 is NaN;
    // the NaN y then travelled into the closed path and threw in drawPath.
    final double waveSpan = size.width <= 0 ? 1.0 : size.width;
    // Wide buttons only need a sample every two pixels; the wave is smooth
    // enough at that resolution and it halves the per-frame path work.
    final step = size.width > 600 ? 2.0 : 1.0;
    for (double x = 0; x <= size.width; x += step) {
      final normalizedX = (x / waveSpan) * 2 * math.pi;
      final y = fillY + math.sin(normalizedX + phase) * amplitude;
      path.lineTo(x, y);
    }

    path.lineTo(size.width, size.height);
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _LiquidWavePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
