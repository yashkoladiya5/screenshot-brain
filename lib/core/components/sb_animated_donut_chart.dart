import 'package:flutter/material.dart';
import 'dart:math' as math;

/// One slice of an [SbAnimatedDonutChart]: a [value] proportional to its
/// sweep angle, painted in [color] and described by [label].
double _finitePositiveTotal(Iterable<SbDonutChartItem> items) {
  var total = 0.0;
  for (final item in items) {
    final value = item.value;
    if (!value.isFinite || value <= 0) continue;
    final next = total + value;
    total = next.isFinite ? next : double.maxFinite;
  }
  return total;
}

class SbDonutChartItem {
  /// Relative size of the slice; non-finite or non-positive values are
  /// treated as zero.
  final double value;

  /// Fill color of the slice.
  final Color color;

  /// Name used in the chart's screen-reader summary.
  final String label;

  const SbDonutChartItem({
    required this.value,
    required this.color,
    required this.label,
  });
}

/// A donut chart whose slices sweep in from the top over
/// [animationDuration] with an ease-out curve, restarting whenever [items]
/// changes.
///
/// Dragging across the ring highlights the slice under the pointer (it
/// expands and gains a shadow); the highlight clears when the drag ends.
/// Under reduced motion the completed chart is drawn immediately. The whole
/// chart is announced to screen readers as "Donut chart. label NN%, ...".
/// Non-positive [radius] or [holeRadius] values are clamped, and the hole
/// never exceeds the radius.
class SbAnimatedDonutChart extends StatefulWidget {
  /// The slices of the chart, drawn in order from the top.
  final List<SbDonutChartItem> items;

  /// Outer radius of the ring; defaults to 120.
  final double radius;

  /// Radius of the centre hole; defaults to 60 and is capped at [radius].
  final double holeRadius;

  /// Length of the sweep-in animation; defaults to 1200 ms. Non-positive
  /// values are bumped to 1 ms because the controller asserts.
  final Duration animationDuration;

  const SbAnimatedDonutChart({
    super.key,
    required this.items,
    this.radius = 120.0,
    this.holeRadius = 60.0,
    this.animationDuration = const Duration(milliseconds: 1200),
  });

  @override
  State<SbAnimatedDonutChart> createState() => _SbAnimatedDonutChartState();
}

class _SbAnimatedDonutChartState extends State<SbAnimatedDonutChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  int? _hoveredIndex;
  bool _reduceMotion = false;

  static Duration _safeDuration(Duration value) =>
      value <= Duration.zero ? const Duration(milliseconds: 1) : value;

  double get _radius =>
      widget.radius.isFinite && widget.radius > 0 ? widget.radius : 0.0;

  double get _holeRadius {
    final hole = widget.holeRadius.isFinite && widget.holeRadius > 0
        ? widget.holeRadius
        : 0.0;
    return hole > _radius ? _radius : hole;
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _safeDuration(widget.animationDuration),
    );
    _controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      // Reduced motion renders the completed chart immediately.
      _controller
        ..stop()
        ..value = 1.0;
    }
  }

  @override
  void didUpdateWidget(SbAnimatedDonutChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animationDuration != oldWidget.animationDuration) {
      _controller.duration = _safeDuration(widget.animationDuration);
    }
    if (widget.items != oldWidget.items) {
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onPanUpdate(Offset localPosition, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final Offset relativePosition = localPosition - center;

    final double distance = relativePosition.distance;
    if (distance < _holeRadius || distance > _radius + 20) {
      if (_hoveredIndex != null) {
        setState(() => _hoveredIndex = null);
      }
      return;
    }

    double angle = math.atan2(relativePosition.dy, relativePosition.dx);
    angle = (angle + math.pi / 2) % (2 * math.pi);
    if (angle < 0) angle += 2 * math.pi;

    final totalValue = _finitePositiveTotal(widget.items);
    if (totalValue <= 0) return;

    double currentAngle = 0;
    for (int i = 0; i < widget.items.length; i++) {
      final value = widget.items[i].value;
      final safeValue = value.isFinite && value > 0 ? value : 0.0;
      final double sweepAngle = (safeValue / totalValue) * 2 * math.pi;
      if (angle >= currentAngle && angle <= currentAngle + sweepAngle) {
        if (_hoveredIndex != i) {
          setState(() => _hoveredIndex = i);
        }
        return;
      }
      currentAngle += sweepAngle;
    }
  }

  @override
  Widget build(BuildContext context) {
    final radius = _radius;
    final holeRadius = _holeRadius;
    final widgetSize = radius * 2 + 40;
    final total = _finitePositiveTotal(widget.items);
    final summary = widget.items
        .where((item) => item.value.isFinite && item.value > 0)
        .map(
          (item) => total <= 0
              ? item.label
              : '${item.label} ${(item.value / total * 100).round()}%',
        )
        .join(', ');

    return Semantics(
      label: summary.isEmpty ? 'Donut chart' : 'Donut chart. $summary',
      child: GestureDetector(
        onPanDown: (details) =>
            _onPanUpdate(details.localPosition, Size(widgetSize, widgetSize)),
        onPanUpdate: (details) =>
            _onPanUpdate(details.localPosition, Size(widgetSize, widgetSize)),
        onPanEnd: (_) => setState(() => _hoveredIndex = null),
        onPanCancel: () => setState(() => _hoveredIndex = null),
        child: SizedBox(
          width: widgetSize,
          height: widgetSize,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return CustomPaint(
                size: Size(widgetSize, widgetSize),
                painter: _DonutChartPainter(
                  items: widget.items,
                  animationValue: Curves.easeOutCubic.transform(
                    _controller.value,
                  ),
                  hoveredIndex: _hoveredIndex,
                  radius: radius,
                  holeRadius: holeRadius,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  final List<SbDonutChartItem> items;
  final double animationValue;
  final int? hoveredIndex;
  final double radius;
  final double holeRadius;

  _DonutChartPainter({
    required this.items,
    required this.animationValue,
    required this.hoveredIndex,
    required this.radius,
    required this.holeRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double totalValue = _finitePositiveTotal(items);

    if (totalValue <= 0) return;

    double currentAngle = -math.pi / 2;

    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      final safeValue = item.value.isFinite && item.value > 0
          ? item.value
          : 0.0;
      final double sweepAngle = (safeValue / totalValue) * 2 * math.pi;
      final double animatedSweepAngle = sweepAngle * animationValue;

      final bool isHovered = i == hoveredIndex;
      final double currentOuterRadius = isHovered ? radius + 15 : radius;

      final Paint paint = Paint()
        ..color = item.color
        ..style = PaintingStyle.fill;

      final Path path = Path();

      path.moveTo(
        center.dx + holeRadius * math.cos(currentAngle),
        center.dy + holeRadius * math.sin(currentAngle),
      );

      path.lineTo(
        center.dx + currentOuterRadius * math.cos(currentAngle),
        center.dy + currentOuterRadius * math.sin(currentAngle),
      );

      path.arcTo(
        Rect.fromCircle(center: center, radius: currentOuterRadius),
        currentAngle,
        animatedSweepAngle,
        false,
      );

      path.lineTo(
        center.dx + holeRadius * math.cos(currentAngle + animatedSweepAngle),
        center.dy + holeRadius * math.sin(currentAngle + animatedSweepAngle),
      );

      path.arcTo(
        Rect.fromCircle(center: center, radius: holeRadius),
        currentAngle + animatedSweepAngle,
        -animatedSweepAngle,
        false,
      );

      path.close();

      if (isHovered) {
        canvas.drawShadow(path, Colors.black, 8, true);
      }

      canvas.drawPath(path, paint);

      currentAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue ||
        oldDelegate.hoveredIndex != hoveredIndex ||
        oldDelegate.radius != radius ||
        oldDelegate.holeRadius != holeRadius ||
        oldDelegate.items != items;
  }
}
