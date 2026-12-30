import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A backdrop of layered rolling waves: [child] sits over [backgroundColor]
/// with one wave per [waveColors] entry anchored to the bottom edge, each
/// layer 20 px taller than the last and rolling through a seamless loop of
/// [animationDuration].
///
/// Under reduced motion the waves freeze at their starting phase. A negative
/// [animationDuration] is clamped to 1 ms because the controller asserts,
/// and a negative [waveHeight] renders as zero.
class SbAnimatedWaveBackground extends StatefulWidget {
  /// The content drawn over the waves.
  final Widget child;

  /// Fill color of each wave layer, bottom-most first.
  final List<Color> waveColors;

  /// Height of the lowest wave layer; defaults to 100.
  final double waveHeight;

  /// Length of one full wave cycle; defaults to 4 seconds.
  final Duration animationDuration;

  /// Backdrop fill behind the waves; defaults to white.
  final Color backgroundColor;

  const SbAnimatedWaveBackground({
    super.key,
    required this.child,
    required this.waveColors,
    this.waveHeight = 100.0,
    this.animationDuration = const Duration(seconds: 4),
    this.backgroundColor = Colors.white,
  });

  @override
  State<SbAnimatedWaveBackground> createState() =>
      _SbAnimatedWaveBackgroundState();
}

class _SbAnimatedWaveBackgroundState extends State<SbAnimatedWaveBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      // AnimationController asserts on a negative duration; clamp it.
      duration: widget.animationDuration.isNegative
          ? const Duration(milliseconds: 1)
          : widget.animationDuration,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      // Freeze the waves at their starting phase; the silhouette of the
      // background is unchanged, it simply stops rolling.
      _controller
        ..stop()
        ..value = 0.0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant SbAnimatedWaveBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animationDuration != oldWidget.animationDuration) {
      _controller.duration = widget.animationDuration.isNegative
          ? const Duration(milliseconds: 1)
          : widget.animationDuration;
      if (!_reduceMotion && !_controller.isAnimating) _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final waveHeight = widget.waveHeight < 0 ? 0.0 : widget.waveHeight;
    return Stack(
      children: [
        // Base Background Color
        Positioned.fill(child: Container(color: widget.backgroundColor)),

        // Multi-layered waves
        ...List.generate(widget.waveColors.length, (index) {
          return Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            // Stagger the height slightly for each wave layer
            height: waveHeight + (index * 20.0),
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return CustomPaint(
                  painter: _WavePainter(
                    animationValue: _controller.value,
                    color: widget.waveColors[index],
                    // Offset the animation for each layer so they don't overlap perfectly
                    layerOffset: index * 0.25,
                    // Give different layers slightly different frequencies
                    frequencyModulator: 1.0 + (index * 0.2),
                  ),
                );
              },
            ),
          );
        }),

        // Content
        Positioned.fill(child: widget.child),
      ],
    );
  }
}

class _WavePainter extends CustomPainter {
  final double animationValue;
  final Color color;
  final double layerOffset;
  final double frequencyModulator;

  _WavePainter({
    required this.animationValue,
    required this.color,
    required this.layerOffset,
    required this.frequencyModulator,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(0, size.height); // Start bottom left

    // We draw the wave at the top of this container
    // The wave uses two combined sine waves to make it look organic rather than mathematical
    // The loop always samples i = 0, so a zero-width band divided 0/0 and the
    // NaN sample was carried into the closed path.
    final double waveSpan = size.width <= 0 ? 1.0 : size.width;
    for (double i = 0; i <= size.width; i++) {
      // Base wave
      final double normalizedX = (i / waveSpan);

      // We calculate time based on the animation value plus the offset for this specific layer
      final double time = (animationValue + layerOffset) * 2 * math.pi;

      // Wave 1: The main slow rolling wave
      final double wave1 =
          math.sin((normalizedX * 2 * math.pi * frequencyModulator) + time) *
          15.0;

      // Wave 2: A faster, smaller wave added to wave 1 to create turbulence
      final double wave2 =
          math.cos(
            (normalizedX * 3 * math.pi * frequencyModulator) - (time * 1.5),
          ) *
          8.0;

      // Y goes down in Flutter, so subtracting wave height pushes the wave UP from the bottom
      // We also start drawing the wave a bit below the top of the container (at 40px)
      path.lineTo(i, 40.0 - wave1 - wave2);
    }

    path.lineTo(size.width, size.height); // Drop down to bottom right
    path.close(); // Close path back to bottom left

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.color != color ||
        oldDelegate.layerOffset != layerOffset ||
        oldDelegate.frequencyModulator != frequencyModulator;
  }
}
