import 'package:flutter/material.dart';
import 'dart:math' as math;

/// An animated circular progress ring: the arc sweeps from the previous
/// value to [value] over [animationDuration] (easing out), with an optional
/// percentage label or arbitrary [centerChild] in the middle.
///
/// [value] is clamped to `0..1` and non-finite input falls back to `0` (the
/// constructor assert alone disappears in release builds); a negative
/// [animationDuration] is treated as zero. Under reduced motion the ring
/// renders at its final value immediately instead of animating.
class SbCircularProgress extends StatefulWidget {
  /// The progress to show, in `0.0..1.0`.
  final double value;

  /// The ring's outer diameter; defaults to `120`.
  final double size;

  /// The ring's stroke width; defaults to `12`.
  final double strokeWidth;

  /// The arc's color; defaults to `colorScheme.primary`.
  final Color? activeColor;

  /// The track's color; defaults to `colorScheme.surfaceContainerHighest`.
  final Color? backgroundColor;

  /// Optional widget centered in the ring (shown instead of the percentage
  /// when [showPercent] is false).
  final Widget? centerChild;

  /// Whether to print the percentage in the center; defaults to true.
  final bool showPercent;

  /// How long the sweep animation takes; defaults to 1200 ms.
  final Duration animationDuration;

  const SbCircularProgress({
    super.key,
    required this.value,
    this.size = 120.0,
    this.strokeWidth = 12.0,
    this.activeColor,
    this.backgroundColor,
    this.centerChild,
    this.showPercent = true,
    this.animationDuration = const Duration(milliseconds: 1200),
  }) : assert(value >= 0.0 && value <= 1.0);

  @override
  State<SbCircularProgress> createState() => _SbCircularProgressState();
}

class _SbCircularProgressState extends State<SbCircularProgress>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  double _previousValue = 0.0;
  bool _reduceMotion = false;

  static double _sanitize(double value) =>
      value.isFinite ? value.clamp(0.0, 1.0) : 0.0;

  static Duration _sanitizeDuration(Duration value) =>
      value.isNegative ? Duration.zero : value;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _sanitizeDuration(widget.animationDuration),
    );

    _animation = Tween<double>(
      begin: _previousValue,
      end: _sanitize(widget.value),
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      // Reduced motion renders the completed ring immediately.
      _controller
        ..stop()
        ..value = 1.0;
    }
  }

  @override
  void didUpdateWidget(SbCircularProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animationDuration != oldWidget.animationDuration) {
      _controller.duration = _sanitizeDuration(widget.animationDuration);
    }
    if (widget.value != oldWidget.value) {
      _previousValue = _sanitize(oldWidget.value);
      _animation =
          Tween<double>(
            begin: _previousValue,
            end: _sanitize(widget.value),
          ).animate(
            CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
          );
      // Reduced motion also skips replay animations on value changes.
      _reduceMotion ? _controller.value = 1.0 : _controller.forward(from: 0.0);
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
    final colorScheme = theme.colorScheme;

    final active = widget.activeColor ?? colorScheme.primary;
    final bg = widget.backgroundColor ?? colorScheme.surfaceContainerHighest;
    final safeValue = widget.value.isFinite
        ? widget.value.clamp(0.0, 1.0)
        : 0.0;
    final percent = (safeValue * 100).round();
    final size = widget.size.isFinite && widget.size > 0 ? widget.size : 0.0;
    final stroke = widget.strokeWidth.isFinite && widget.strokeWidth > 0
        ? widget.strokeWidth.clamp(0.0, size / 2)
        : 0.0;

    return Semantics(
      label: '$percent% complete',
      value: '$percent%',
      child: SizedBox(
        width: size,
        height: size,
        child: AnimatedBuilder(
          animation: _animation,
          builder: (context, child) {
            return Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: Size(size, size),
                  painter: _CircularProgressPainter(
                    progress: _animation.value,
                    activeColor: active,
                    backgroundColor: bg,
                    strokeWidth: stroke,
                  ),
                ),
                if (widget.centerChild != null)
                  widget.centerChild!
                else if (widget.showPercent)
                  Text(
                    // The sweep arc uses the animated value directly; truncating
                    // the label made it sit a whole percent behind the ring.
                    '${(_animation.value.clamp(0.0, 1.0) * 100).round()}%',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CircularProgressPainter extends CustomPainter {
  final double progress;
  final Color activeColor;
  final Color backgroundColor;
  final double strokeWidth;

  _CircularProgressPainter({
    required this.progress,
    required this.activeColor,
    required this.backgroundColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // Draw background circle
    final bgPaint = Paint()
      ..color = backgroundColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(center, radius, bgPaint);

    // Draw active arc
    if (progress > 0) {
      final activePaint = Paint()
        ..color = activeColor
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2, // Start at 12 o'clock
        2 * math.pi * progress,
        false,
        activePaint,
      );

      // Draw glow
      final glowPaint = Paint()
        ..color = activeColor.withValues(alpha: 0.3)
        ..strokeWidth = strokeWidth * 2
        ..style = PaintingStyle.stroke
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0)
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        glowPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CircularProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
