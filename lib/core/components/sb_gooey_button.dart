import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A gooey button: [child] sits on an organic blob shape whose four edges
/// wobble with layered sine waves (3 px and 2 px amplitudes) on a 1.5 s
/// loop, all filled in [color].
///
/// Under reduced motion the blob freezes mid-wobble. Tapping anywhere on
/// the [width] x [height] box invokes [onPressed]; non-finite or
/// non-positive dimensions render as zero. Screen readers see a button with
/// the child's content.
class SbGooeyButton extends StatefulWidget {
  /// The button label/content drawn over the blob.
  final Widget child;

  /// Invoked when the button is tapped.
  final VoidCallback onPressed;

  /// Fill color of the blob; defaults to deep purple accent.
  final Color color;

  /// Width of the button box; defaults to 160.
  final double width;

  /// Height of the button box; defaults to 60.
  final double height;

  const SbGooeyButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.color = Colors.deepPurpleAccent,
    this.width = 160.0,
    this.height = 60.0,
  });

  @override
  State<SbGooeyButton> createState() => _SbGooeyButtonState();
}

class _SbGooeyButtonState extends State<SbGooeyButton>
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
    return Semantics(
      button: true,
      onTap: widget.onPressed,
      child: GestureDetector(
        onTap: widget.onPressed,
        child: SizedBox(
          // The box itself asserts on negative/NaN dimensions (the painter
          // Size below is only one of the two consumers of these values).
          width: widget.width.isFinite && widget.width > 0
              ? widget.width
              : 0.0,
          height: widget.height.isFinite && widget.height > 0
              ? widget.height
              : 0.0,
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return CustomPaint(
                    // A negative canvas size handed the painter inverted
                    // coordinates; clamp the box the widget already renders.
                    size: Size(
                      widget.width.isFinite && widget.width > 0
                          ? widget.width
                          : 0.0,
                      widget.height.isFinite && widget.height > 0
                          ? widget.height
                          : 0.0,
                    ),
                    painter: _GooeyPainter(
                      animationValue: _controller.value,
                      color: widget.color,
                    ),
                  );
                },
              ),
              widget.child,
            ],
          ),
        ),
      ),
    );
  }
}

class _GooeyPainter extends CustomPainter {
  final double animationValue;
  final Color color;

  _GooeyPainter({required this.animationValue, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final double width = size.width;
    final double height = size.height;

    // Use multiple sine waves at different phases to create an organic, morphing blob edge
    final double phase1 = animationValue * 2 * math.pi;
    final double phase2 = (animationValue * 2 * math.pi) * 1.5;

    final path = Path();

    // Start at top left
    path.moveTo(0, height / 2);

    // Top Edge
    for (double x = 0; x <= width; x++) {
      final double normalizedX = (x / width) * 2 * math.pi;
      // Wobble Y based on X and time
      final double yWobble =
          math.sin(normalizedX + phase1) * 3 +
          math.cos(normalizedX * 2 + phase2) * 2;
      path.lineTo(x, 0 + yWobble + 5);
    }

    // Right Edge
    for (double y = 0; y <= height; y++) {
      final double normalizedY = (y / height) * 2 * math.pi;
      final double xWobble =
          math.cos(normalizedY + phase2) * 3 +
          math.sin(normalizedY * 2 + phase1) * 2;
      path.lineTo(width + xWobble - 5, y);
    }

    // Bottom Edge
    for (double x = width; x >= 0; x--) {
      final double normalizedX = (x / width) * 2 * math.pi;
      final double yWobble =
          math.sin(normalizedX + phase2) * 3 +
          math.cos(normalizedX * 2 + phase1) * 2;
      path.lineTo(x, height + yWobble - 5);
    }

    // Left Edge
    for (double y = height; y >= 0; y--) {
      final double normalizedY = (y / height) * 2 * math.pi;
      final double xWobble =
          math.cos(normalizedY + phase1) * 3 +
          math.sin(normalizedY * 2 + phase2) * 2;
      path.lineTo(0 + xWobble + 5, y);
    }

    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _GooeyPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.color != color;
  }
}
