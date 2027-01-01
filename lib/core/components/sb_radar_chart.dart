import 'package:flutter/material.dart';
import 'dart:math' as math;

/// One axis of an [SbRadarChart]: a [label] and a normalized [value]
/// (0.0-1.0, asserted in range).
class SbRadarChartData {
  /// Axis name drawn around the chart and read in the summary.
  final String label;

  /// Value on this axis; must be between 0.0 and 1.0.
  final double value;

  const SbRadarChartData({required this.label, required this.value})
    : assert(value >= 0.0 && value <= 1.0);
}

/// A radar (spider) chart: [data] axes drawn as a web of [gridSteps]
/// concentric polygons (clamped to 1-10) in [gridColor], with the data
/// polygon filled and stroked in [activeColor] at 30% fill, dots on each
/// vertex and bold labels around the outside.
///
/// Requires at least three data points; values are clamped to 0-1 (NaN
/// renders as 0) and a non-finite or non-positive [size] renders as zero.
/// Labels sit inside a 75% radius so they never clip. Announced to screen
/// readers as "Radar chart." plus "label NN%" pairs.
class SbRadarChart extends StatelessWidget {
  /// The axes of the chart, starting at 12 o'clock; at least 3 are
  /// required.
  final List<SbRadarChartData> data;

  /// Side length of the chart; defaults to 250.
  final double size;

  /// Color of the data polygon, dots and labels; defaults to the theme's
  /// primary.
  final Color? activeColor;

  /// Color of the web and spokes; defaults to a half-alpha outline variant.
  final Color? gridColor;

  /// Number of concentric grid levels; clamped to 1-10, defaults to 4.
  final int gridSteps;

  const SbRadarChart({
    super.key,
    required this.data,
    this.size = 250.0,
    this.activeColor,
    this.gridColor,
    this.gridSteps = 4,
  }) : assert(data.length >= 3, 'Radar chart requires at least 3 data points');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final active = activeColor ?? colorScheme.primary;
    final grid = gridColor ?? colorScheme.outlineVariant.withValues(alpha: 0.5);
    final safeSize = size.isFinite && size > 0 ? size : 0.0;
    final steps = gridSteps.clamp(1, 10);
    final summary = data
        .map((d) {
          final value = d.value.isFinite ? d.value.clamp(0.0, 1.0) : 0.0;
          return '${d.label} ${(value * 100).round()}%';
        })
        .join(', ');

    return Semantics(
      label: 'Radar chart. $summary',
      child: SizedBox(
        width: safeSize,
        height: safeSize,
        child: CustomPaint(
          size: Size(safeSize, safeSize),
          painter: _RadarChartPainter(
            data: data,
            activeColor: active,
            gridColor: grid,
            gridSteps: steps,
            textStyle:
                theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.bold,
                ) ??
                const TextStyle(),
            textDirection: Directionality.of(context),
          ),
        ),
      ),
    );
  }
}

class _RadarChartPainter extends CustomPainter {
  final List<SbRadarChartData> data;
  final Color activeColor;
  final Color gridColor;
  final int gridSteps;
  final TextStyle textStyle;
  final TextDirection textDirection;

  _RadarChartPainter({
    required this.data,
    required this.activeColor,
    required this.gridColor,
    required this.gridSteps,
    required this.textStyle,
    required this.textDirection,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    // Leave room for text labels
    final radius = (size.width / 2) * 0.75;
    if (data.isEmpty) return;
    final angleStep = (2 * math.pi) / data.length;

    // 1. Draw Grid Web
    final gridPaint = Paint()
      ..color = gridColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (int step = 1; step <= gridSteps; step++) {
      final stepRadius = radius * (step / gridSteps);
      final path = Path();

      for (int i = 0; i < data.length; i++) {
        final angle = -math.pi / 2 + (i * angleStep);
        final x = center.dx + stepRadius * math.cos(angle);
        final y = center.dy + stepRadius * math.sin(angle);

        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }

    // 2. Draw Spokes
    for (int i = 0; i < data.length; i++) {
      final angle = -math.pi / 2 + (i * angleStep);
      final x = center.dx + radius * math.cos(angle);
      final y = center.dy + radius * math.sin(angle);
      canvas.drawLine(center, Offset(x, y), gridPaint);
    }

    // 3. Draw Data Polygon
    final dataPath = Path();
    for (int i = 0; i < data.length; i++) {
      final angle = -math.pi / 2 + (i * angleStep);
      final value = data[i].value.isFinite
          ? data[i].value.clamp(0.0, 1.0)
          : 0.0;
      final dataRadius = radius * value;
      final x = center.dx + dataRadius * math.cos(angle);
      final y = center.dy + dataRadius * math.sin(angle);

      if (i == 0) {
        dataPath.moveTo(x, y);
      } else {
        dataPath.lineTo(x, y);
      }
    }
    dataPath.close();

    // Fill data polygon
    final fillPaint = Paint()
      ..color = activeColor.withValues(alpha: 0.3)
      ..style = PaintingStyle.fill;
    canvas.drawPath(dataPath, fillPaint);

    // Stroke data polygon
    final strokePaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawPath(dataPath, strokePaint);

    // Draw data points
    final pointPaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.fill;
    for (int i = 0; i < data.length; i++) {
      final angle = -math.pi / 2 + (i * angleStep);
      final value = data[i].value.isFinite
          ? data[i].value.clamp(0.0, 1.0)
          : 0.0;
      final dataRadius = radius * value;
      final x = center.dx + dataRadius * math.cos(angle);
      final y = center.dy + dataRadius * math.sin(angle);
      canvas.drawCircle(Offset(x, y), 4.0, pointPaint);

      // Draw white center
      canvas.drawCircle(Offset(x, y), 2.0, Paint()..color = Colors.white);
    }

    // 4. Draw Labels
    final textPainter = TextPainter(textDirection: textDirection);
    for (int i = 0; i < data.length; i++) {
      final angle = -math.pi / 2 + (i * angleStep);
      // Push text outside the maximum radius
      final labelRadius = radius * 1.25;
      final x = center.dx + labelRadius * math.cos(angle);
      final y = center.dy + labelRadius * math.sin(angle);

      textPainter.text = TextSpan(text: data[i].label, style: textStyle);
      textPainter.layout();

      // Center the text on the calculated coordinate
      textPainter.paint(
        canvas,
        Offset(x - (textPainter.width / 2), y - (textPainter.height / 2)),
      );
    }
    textPainter.dispose();
  }

  @override
  bool shouldRepaint(covariant _RadarChartPainter oldDelegate) {
    return oldDelegate.data != data ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.gridSteps != gridSteps ||
        oldDelegate.textStyle != textStyle ||
        oldDelegate.textDirection != textDirection;
  }
}
