import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../design/tokens.dart';

/// A horizontal liquid progress bar: the fill eases toward [value] (clamped
/// 0-1, NaN renders as 0) over 800 ms while its leading edge ripples with
/// two layered waves on a 2 s loop, settling to a flat rectangle at 100%.
///
/// The bar is clipped to [borderRadius] (default fully rounded), fills
/// [backgroundColor] behind the liquid ([color], default the theme's
/// primary), and shows the rounded percentage in shadowed white when
/// [showPercentage] is true. Under reduced motion the fill level stays
/// accurate while the wave freezes. Non-finite [height] or [borderRadius]
/// render as zero; an unlimited width falls back to the screen width.
class SbLiquidProgress extends StatefulWidget {
  /// Fill fraction from 0.0 to 1.0; clamped, NaN renders as 0.
  final double value;

  /// Width of the bar; defaults to the screen width.
  final double width;

  /// Height of the bar; defaults to 40.
  final double height;

  /// Color of the liquid fill; defaults to the theme's primary.
  final Color? color;

  /// Color behind the liquid; defaults to the theme's surface container.
  final Color? backgroundColor;

  /// Corner radius of the bar; defaults to fully rounded.
  final double borderRadius;

  /// Whether to print the percentage over the fill; defaults to true.
  final bool showPercentage;

  const SbLiquidProgress({
    super.key,
    required this.value,
    this.width = double.infinity,
    this.height = 40.0,
    this.color,
    this.backgroundColor,
    this.borderRadius = SBRadius.full,
    this.showPercentage = true,
  });

  @override
  State<SbLiquidProgress> createState() => _SbLiquidProgressState();
}

class _SbLiquidProgressState extends State<SbLiquidProgress>
    with SingleTickerProviderStateMixin {
  late AnimationController _waveController;
  bool _reduceMotion = false;
  double _oldValue = 0.0;

  static double _sanitize(double value) =>
      value.isFinite ? value.clamp(0.0, 1.0) : 0.0;

  @override
  void initState() {
    super.initState();
    _oldValue = _sanitize(widget.value);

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
      // The fill level is still accurate; only the lapping wave is frozen.
      _waveController
        ..stop()
        ..value = 0.5;
    } else if (!_waveController.isAnimating) {
      _waveController.repeat();
    }
  }

  @override
  void didUpdateWidget(SbLiquidProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _oldValue = _sanitize(oldWidget.value);
    }
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final liquidColor = widget.color ?? theme.colorScheme.primary;
    final bgColor =
        widget.backgroundColor ?? theme.colorScheme.surfaceContainerHighest;
    final width = widget.width.isFinite && widget.width > 0
        ? widget.width
        : double.infinity;
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    final radius = widget.borderRadius.isFinite && widget.borderRadius > 0
        ? widget.borderRadius
        : 0.0;
    final value = _sanitize(widget.value);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: _oldValue, end: value),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutCubic,
      builder: (context, fillValue, child) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Container(
            width: width,
            height: height,
            color: bgColor,
            child: Stack(
              children: [
                // Liquid Fill Background
                AnimatedBuilder(
                  animation: _waveController,
                  builder: (context, child) {
                    return CustomPaint(
                      size: Size(
                        // sizeOf keeps the dependency on the screen width
                        // only; the full MediaQuery.of rebuilds every bar on
                        // unrelated media changes (padding, insets, …).
                        width == double.infinity
                            ? MediaQuery.sizeOf(context).width
                            : width,
                        height,
                      ),
                      painter: _LiquidPainter(
                        fillValue: fillValue,
                        wavePhase: _waveController.value * math.pi * 2,
                        color: liquidColor,
                      ),
                    );
                  },
                ),

                // Percentage Text
                if (widget.showPercentage)
                  Center(
                    child: Text(
                      // Rounds instead of truncating so the number matches the
                      // liquid level it sits on.
                      '${(fillValue.clamp(0.0, 1.0) * 100).round()}%',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        // MixBlendMode equivalent in Flutter is tricky for text over dynamic backgrounds.
                        // We'll use a shadow to ensure legibility.
                        color: Colors.white,
                        shadows: [
                          const Shadow(color: Colors.black45, blurRadius: 4.0),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LiquidPainter extends CustomPainter {
  final double fillValue;
  final double wavePhase;
  final Color color;

  _LiquidPainter({
    required this.fillValue,
    required this.wavePhase,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final double activeWidth = size.width * fillValue;
    if (activeWidth <= 0) return;

    // We draw two waves to give depth
    _drawWave(
      canvas,
      size,
      activeWidth,
      wavePhase,
      color.withValues(alpha: 0.5),
      amplitude: 6.0,
      offset: 0,
    );
    _drawWave(
      canvas,
      size,
      activeWidth,
      wavePhase + math.pi,
      color,
      amplitude: 4.0,
      offset: 2.0,
    );
  }

  void _drawWave(
    Canvas canvas,
    Size size,
    double activeWidth,
    double phase,
    Color waveColor, {
    required double amplitude,
    required double offset,
  }) {
    final paint = Paint()
      ..color = waveColor
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(0, size.height);
    path.lineTo(0, 0); // Start at top left

    // If fully filled, just draw a rectangle, no wave
    if (fillValue >= 1.0) {
      path.lineTo(activeWidth, 0);
      path.lineTo(activeWidth, size.height);
      path.close();
      canvas.drawPath(path, paint);
      return;
    }

    // Draw the top edge (which is a vertical line in this horizontal bar)
    // Wait, if it's a horizontal bar, the wave should be on the vertical edge!

    // Wave on the right edge
    path.lineTo(activeWidth - amplitude, 0); // go to top right (minus wave amp)

    // Draw the wavy vertical edge
    final int segments = 40;
    for (int i = 0; i <= segments; i++) {
      final double y = (size.height / segments) * i;
      final double waveShift =
          math.sin((y / size.height * math.pi * 2) + phase) * amplitude;
      path.lineTo(activeWidth - amplitude + waveShift - offset, y);
    }

    path.lineTo(0, size.height);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _LiquidPainter oldDelegate) {
    return oldDelegate.fillValue != fillValue ||
        oldDelegate.wavePhase != wavePhase ||
        oldDelegate.color != color;
  }
}
