import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../design/tokens.dart';

/// One slice of an [SbInteractivePieChart]: a [value] proportional to its
/// sweep angle, painted in [color] and named by [label] in the legend and
/// screen-reader summary.
class SbPieChartData {
  /// Relative size of the slice; non-finite or non-positive values are
  /// ignored.
  final double value;

  /// Fill color of the slice and its legend dot.
  final Color color;

  /// Name shown in the legend and read in the chart's summary.
  final String label;

  const SbPieChartData({
    required this.value,
    required this.color,
    required this.label,
  });
}

/// An interactive pie or donut chart: [data] slices sweep in from 12
/// o'clock over 800 ms with an ease-out-cubic curve (replaying whenever
/// [data] changes), with a tap-selectable legend of colored dots below.
///
/// Tapping a slice selects it — the slice pops out by 8 px (or gains 4 px
/// of stroke on a donut) while the other slices and legend entries fade to
/// 40% and the selected legend label turns bold; tapping the same slice
/// again, or outside the outer ring or inside the donut hole, clears the
/// selection. A [donutWidth] above 0 draws a donut ring clamped to half
/// [size]; 0 draws a filled pie. Non-finite or non-positive [size] renders
/// as zero and the legend fade honours reduced motion. Announced to screen
/// readers as "Pie chart." plus "label value" pairs.
class SbInteractivePieChart extends StatefulWidget {
  /// The slices, drawn from 12 o'clock in order.
  final List<SbPieChartData> data;

  /// Diameter of the chart; defaults to 200.
  final double size;

  /// Thickness of the ring; greater than 0 draws a donut, 0 draws a filled
  /// pie. Clamped to half [size].
  final double donutWidth;

  const SbInteractivePieChart({
    super.key,
    required this.data,
    this.size = 200.0,
    this.donutWidth = 0.0,
  });

  @override
  State<SbInteractivePieChart> createState() => _SbInteractivePieChartState();
}

class _SbInteractivePieChartState extends State<SbInteractivePieChart>
    with SingleTickerProviderStateMixin {
  int? _selectedIndex;
  late AnimationController _controller;

  double get _size =>
      widget.size.isFinite && widget.size > 0 ? widget.size : 0.0;

  double get _donutWidth {
    final width = widget.donutWidth.isFinite && widget.donutWidth > 0
        ? widget.donutWidth
        : 0.0;
    return width > _size / 2 ? _size / 2 : width;
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _controller.forward();
  }

  @override
  void didUpdateWidget(SbInteractivePieChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.data != oldWidget.data) {
      _controller.value = 0.0;
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    final center = Offset(_size / 2, _size / 2);
    final position = details.localPosition;
    final dx = position.dx - center.dx;
    final dy = position.dy - center.dy;

    // Calculate distance from center
    final distance = math.sqrt(dx * dx + dy * dy);

    // Check if outside pie chart or inside donut hole
    final outerRadius = _size / 2;
    final innerRadius = _donutWidth > 0 ? outerRadius - _donutWidth : 0.0;

    if (distance > outerRadius || distance < innerRadius) {
      setState(() {
        _selectedIndex = null;
      });
      return;
    }

    // Calculate angle from 12 o'clock (standard starting position)
    // math.atan2(y, x) returns angle from 3 o'clock.
    // We want 12 o'clock to be 0 radians.
    double tapAngle = math.atan2(dy, dx) + math.pi / 2;
    if (tapAngle < 0) {
      tapAngle += 2 * math.pi;
    }

    // Calculate which segment was tapped
    double total = 0;
    for (final d in widget.data) {
      if (d.value.isFinite && d.value > 0) total += d.value;
    }
    if (total <= 0) return;

    double currentAngle = 0;
    for (int i = 0; i < widget.data.length; i++) {
      final sweepAngle = (widget.data[i].value / total) * 2 * math.pi;
      if (tapAngle >= currentAngle && tapAngle <= currentAngle + sweepAngle) {
        setState(() {
          _selectedIndex = (_selectedIndex == i) ? null : i;
        });
        return;
      }
      currentAngle += sweepAngle;
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final summary = widget.data
        .map(
          (d) =>
              '${d.label} ${d.value.isFinite ? d.value.toStringAsFixed(0) : 0}',
        )
        .join(', ');
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: summary.isEmpty ? 'Pie chart' : 'Pie chart. $summary',
          excludeSemantics: true,
          child: GestureDetector(
            onTapDown: _onTapDown,
            child: SizedBox(
              width: _size,
              height: _size,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return CustomPaint(
                    size: Size(_size, _size),
                    painter: _PieChartPainter(
                      data: widget.data,
                      selectedIndex: _selectedIndex,
                      progress: CurvedAnimation(
                        parent: _controller,
                        curve: Curves.easeOutCubic,
                      ).value,
                      donutWidth: _donutWidth,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: SBSpacing.xl),
        // Legend
        Wrap(
          spacing: SBSpacing.md,
          runSpacing: SBSpacing.sm,
          alignment: WrapAlignment.center,
          children: List.generate(widget.data.length, (index) {
            final item = widget.data[index];
            final isSelected = _selectedIndex == index;

            return AnimatedOpacity(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              opacity: _selectedIndex == null || isSelected ? 1.0 : 0.4,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: item.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    item.label,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _PieChartPainter extends CustomPainter {
  final List<SbPieChartData> data;
  final int? selectedIndex;
  final double progress;
  final double donutWidth;

  _PieChartPainter({
    required this.data,
    required this.selectedIndex,
    required this.progress,
    required this.donutWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty || progress == 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = size.width / 2;

    double total = 0;
    for (final d in data) {
      if (d.value.isFinite && d.value > 0) total += d.value;
    }
    if (total <= 0) return;

    double startAngle = -math.pi / 2; // 12 o'clock

    for (int i = 0; i < data.length; i++) {
      final item = data[i];
      final sweepAngle = (item.value / total) * 2 * math.pi * progress;
      final isSelected = selectedIndex == i;
      final isFaded = selectedIndex != null && !isSelected;

      // Outer radius increases slightly if selected
      final radius = baseRadius + (isSelected ? 8.0 : 0.0);

      final paint = Paint()
        ..color = isFaded ? item.color.withValues(alpha: 0.4) : item.color
        ..style = donutWidth > 0 ? PaintingStyle.stroke : PaintingStyle.fill;

      if (donutWidth > 0) {
        paint.strokeWidth = donutWidth + (isSelected ? 4.0 : 0.0);
        // Draw arc for donut
        canvas.drawArc(
          Rect.fromCircle(
            center: center,
            radius: radius - (paint.strokeWidth / 2),
          ),
          startAngle,
          sweepAngle,
          false,
          paint,
        );
      } else {
        // Draw filled arc for pie
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius),
          startAngle,
          sweepAngle,
          true,
          paint,
        );
      }

      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _PieChartPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.data != data ||
        oldDelegate.donutWidth != donutWidth;
  }
}
