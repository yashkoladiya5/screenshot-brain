import 'package:flutter/material.dart';
import 'dart:math' as math;

/// One bubble of an [SbBubbleChart]: positioned at ([x], [y]) as fractions
/// of the chart's width and height (y measured from the bottom), drawn as a
/// 3D-shaded sphere of [size] radius in [color], with an optional [label]
/// painted inside when the bubble is big enough.
class SbBubbleData {
  /// Horizontal position as a fraction of the chart width (0.0-1.0,
  /// clamped); non-finite bubbles are skipped.
  final double x;

  /// Vertical position as a fraction of the chart height (0.0-1.0 from the
  /// bottom, clamped); non-finite bubbles are skipped.
  final double y;

  /// Base radius of the sphere; negative values render as zero.
  final double size;

  /// Fill color of the sphere; also tints its shadow and picks the label
  /// ink by luminance.
  final Color color;

  /// Optional text drawn inside the bubble once its radius exceeds 15.
  final String? label;

  const SbBubbleData({
    required this.x,
    required this.y,
    required this.size,
    required this.color,
    this.label,
  });
}

/// A bubble chart plotting [data] as gradient-shaded spheres that spring in
/// from zero radius over 1.2 s with an elastic curve when [animated] is
/// true, replaying whenever [data] changes.
///
/// Under reduced motion — or with [animated] false — the finished bubbles
/// are drawn immediately. Non-finite [height]/[width] values fall back to
/// zero. The chart is announced to screen readers as "Bubble chart." plus
/// each bubble's label (or size when unlabeled).
class SbBubbleChart extends StatefulWidget {
  /// The bubbles to plot.
  final List<SbBubbleData> data;

  /// Height of the chart; defaults to 300.
  final double height;

  /// Width of the chart; defaults to the incoming width constraint.
  final double width;

  /// Whether bubbles spring in on load and on data change; defaults to
  /// true.
  final bool animated;

  const SbBubbleChart({
    super.key,
    required this.data,
    this.height = 300.0,
    this.width = double.infinity,
    this.animated = true,
  });

  @override
  State<SbBubbleChart> createState() => _SbBubbleChartState();
}

class _SbBubbleChartState extends State<SbBubbleChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late CurvedAnimation _animation;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _animation = CurvedAnimation(parent: _controller, curve: Curves.elasticOut);

    if (widget.animated) {
      _controller.forward();
    } else {
      _controller.value = 1.0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      // Reduced motion renders the finished bubbles immediately.
      _controller
        ..stop()
        ..value = 1.0;
    }
  }

  @override
  void didUpdateWidget(SbBubbleChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.data != oldWidget.data &&
        widget.animated &&
        !_reduceMotion) {
      _controller.forward(from: 0.0);
    } else if (widget.animated != oldWidget.animated) {
      // Toggling animated off must land on the finished state instead of
      // freezing mid-spring.
      _controller.value = widget.animated && !_reduceMotion ? 0.0 : 1.0;
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    final width = widget.width.isFinite
        ? (widget.width < 0 ? 0.0 : widget.width)
        : 0.0;
    final summary = widget.data
        .map((bubble) => bubble.label ?? bubble.size.toStringAsFixed(0))
        .join(', ');
    return Semantics(
      label: summary.isEmpty ? 'Bubble chart' : 'Bubble chart. $summary',
      child: SizedBox(
        height: height,
        width: width,
        child: AnimatedBuilder(
          animation: _animation,
          builder: (context, child) {
            return CustomPaint(
              painter: _BubblePainter(
                data: widget.data,
                progress: _animation.value,
                theme: Theme.of(context),
                textScaler: MediaQuery.textScalerOf(context),
                textDirection: Directionality.of(context),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _BubblePainter extends CustomPainter {
  final List<SbBubbleData> data;
  final double progress;
  final ThemeData theme;
  final TextScaler textScaler;
  final TextDirection textDirection;

  _BubblePainter({
    required this.data,
    required this.progress,
    required this.theme,
    required this.textScaler,
    required this.textDirection,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final textPainter = TextPainter(
      textDirection: textDirection,
      textAlign: TextAlign.center,
      textScaler: textScaler,
    );

    for (var bubble in data) {
      if (!bubble.x.isFinite || !bubble.y.isFinite || !bubble.size.isFinite) {
        continue;
      }
      // Calculate center position
      final centerX = bubble.x.clamp(0.0, 1.0) * size.width;
      final centerY =
          size.height -
          (bubble.y.clamp(0.0, 1.0) * size.height); // Invert Y axis

      final currentRadius = math.max(0.0, bubble.size) * progress;

      if (currentRadius <= 0) continue;

      // Draw shadow
      final shadowPaint = Paint()
        ..color = bubble.color.withValues(alpha: 0.3 * progress)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);

      canvas.drawCircle(
        Offset(centerX, centerY + 8),
        currentRadius * 0.9,
        shadowPaint,
      );

      // Draw bubble
      final paint = Paint()
        ..color = bubble.color
        ..style = PaintingStyle.fill;

      // Add gradient to make it look like a 3D sphere
      final gradient = RadialGradient(
        center: const Alignment(-0.3, -0.3),
        radius: 0.8,
        colors: [
          Colors.white.withValues(alpha: 0.6),
          bubble.color,
          bubble.color.withValues(
            alpha: 0.8,
          ), // using raw opacity here as we're mixing with base color
        ],
        stops: const [0.0, 0.4, 1.0],
      );

      final rect = Rect.fromCircle(
        center: Offset(centerX, centerY),
        radius: currentRadius,
      );
      paint.shader = gradient.createShader(rect);

      canvas.drawCircle(Offset(centerX, centerY), currentRadius, paint);

      // Draw text label if exists and bubble is large enough
      if (bubble.label != null && currentRadius > 15) {
        textPainter.text = TextSpan(
          text: bubble.label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: bubble.color.computeLuminance() > 0.5
                ? Colors.black87
                : Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: math.max(8, currentRadius / 3), // Scale text with bubble
          ),
        );
        textPainter.layout(maxWidth: currentRadius * 1.8); // Ensure it fits

        textPainter.paint(
          canvas,
          Offset(
            centerX - (textPainter.width / 2),
            centerY - (textPainter.height / 2),
          ),
        );
      }
    }
    textPainter.dispose();
  }

  @override
  bool shouldRepaint(covariant _BubblePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.data != data ||
        oldDelegate.theme != theme ||
        oldDelegate.textScaler != textScaler ||
        oldDelegate.textDirection != textDirection;
  }
}
