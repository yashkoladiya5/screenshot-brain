import 'package:flutter/material.dart';
import 'dart:math' as math;

class SbCircularChartData {
  final double value;
  final Color color;
  final String? label;

  const SbCircularChartData({
    required this.value,
    required this.color,
    this.label,
  });
}

class SbCircularChart extends StatefulWidget {
  final List<SbCircularChartData> data;
  final double size;
  final double strokeWidth;
  final Widget? centerChild;
  final Duration animationDuration;
  final double gap; // Gap between segments in degrees

  const SbCircularChart({
    super.key,
    required this.data,
    this.size = 200.0,
    this.strokeWidth = 24.0,
    this.centerChild,
    this.animationDuration = const Duration(milliseconds: 1000),
    this.gap = 4.0,
  });

  @override
  State<SbCircularChart> createState() => _SbCircularChartState();
}

class _SbCircularChartState extends State<SbCircularChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  bool _reduceMotion = false;

  static Duration _safeDuration(Duration value) =>
      value <= Duration.zero ? const Duration(milliseconds: 1) : value;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _safeDuration(widget.animationDuration),
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      // Reduced motion shows the finished chart immediately.
      _controller
        ..stop()
        ..value = 1.0;
    }
  }

  @override
  void didUpdateWidget(SbCircularChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Simple re-trigger if data changes
    if (widget.animationDuration != oldWidget.animationDuration) {
      _controller.duration = _safeDuration(widget.animationDuration);
    }
    if (widget.data != oldWidget.data) {
      // Reduced motion also skips the replay: data swaps land on the full
      // chart instead of animating in again.
      _controller.value = 0.0;
      _reduceMotion ? _controller.value = 1.0 : _controller.forward();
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
    final strokeWidth = widget.strokeWidth.isFinite && widget.strokeWidth > 0
        ? widget.strokeWidth.clamp(0.0, size / 2)
        : 0.0;
    final gap = widget.gap.isFinite ? widget.gap.clamp(0.0, 45.0) : 0.0;
    final total = widget.data.fold<double>(
      0,
      (sum, item) =>
          sum + (item.value.isFinite && item.value > 0 ? item.value : 0),
    );
    final summary = widget.data
        .where((item) => item.value.isFinite && item.value > 0)
        .map(
          (item) => total <= 0
              ? (item.label ?? item.value.toStringAsFixed(1))
              : '${item.label ?? 'Segment'} ${(item.value / total * 100).round()}%',
        )
        .join(', ');
    return Semantics(
      label: summary.isEmpty ? 'Chart' : 'Chart. $summary',
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _animation,
              builder: (context, child) {
                return CustomPaint(
                  size: Size(size, size),
                  painter: _CircularChartPainter(
                    data: widget.data,
                    progress: _animation.value,
                    strokeWidth: strokeWidth,
                    gapDegrees: gap,
                  ),
                );
              },
            ),
            if (widget.centerChild != null)
              Container(
                width: math.max(0.0, size - (strokeWidth * 2) - 16),
                height: math.max(0.0, size - (strokeWidth * 2) - 16),
                alignment: Alignment.center,
                child: widget.centerChild!,
              ),
          ],
        ),
      ),
    );
  }
}

class _CircularChartPainter extends CustomPainter {
  final List<SbCircularChartData> data;
  final double progress;
  final double strokeWidth;
  final double gapDegrees;

  _CircularChartPainter({
    required this.data,
    required this.progress,
    required this.strokeWidth,
    required this.gapDegrees,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    if (radius <= 0) return;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Calculate total value
    double total = 0;
    for (var d in data) {
      if (d.value.isFinite && d.value > 0) total += d.value;
    }
    if (total <= 0) return;

    final gapRadians = (gapDegrees * math.pi) / 180.0;

    // If only one item, don't draw a gap
    final effectiveGap = data.length > 1 ? gapRadians : 0.0;

    // Calculate total sweep available (2pi minus gaps)
    final totalAvailableRadians = (2 * math.pi) - (effectiveGap * data.length);
    if (totalAvailableRadians <= 0) return;

    double startAngle = -math.pi / 2; // Start at 12 o'clock

    for (var item in data) {
      // Calculate this segment's raw portion of the whole
      final safeValue = item.value.isFinite && item.value > 0
          ? item.value
          : 0.0;
      final portion = safeValue / total;

      // Calculate actual sweep angle based on available space and animation progress
      final sweepAngle = (portion * totalAvailableRadians) * progress;

      if (sweepAngle > 0) {
        final paint = Paint()
          ..color = item.color
          ..strokeWidth = strokeWidth
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;

        canvas.drawArc(rect, startAngle, sweepAngle, false, paint);
      }

      // Move start angle forward for the next segment, including the gap
      // Only include the gap if we actually drew a segment (progress > 0)
      startAngle += sweepAngle + (progress > 0 ? effectiveGap : 0);
    }
  }

  @override
  bool shouldRepaint(covariant _CircularChartPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.gapDegrees != gapDegrees ||
        oldDelegate.data != data;
  }
}
