import 'package:flutter/material.dart';

/// A tiny trend line: [data] is scaled to the widget's box and painted as a
/// polyline with a fading gradient fill beneath it.
///
/// Non-finite samples are dropped before painting and from the semantics
/// summary, which announces "Sparkline. v1.0, v2.5, ..." (one decimal per
/// value) or just "Sparkline" when no finite samples remain. Fewer than two
/// finite samples paints nothing; an empty [data] renders a shrink-wrapped
/// box. A non-finite or non-positive [lineWidth] paints no stroke.
class SbSparkline extends StatelessWidget {
  /// The samples to plot, oldest first.
  final List<double> data;

  /// The line and fill color; defaults to `colorScheme.primary`.
  final Color? color;

  /// The line's stroke width; defaults to `2`.
  final double lineWidth;

  const SbSparkline({
    super.key,
    required this.data,
    this.color,
    this.lineWidth = 2.0,
  });

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final lineColor = color ?? theme.colorScheme.primary;
    final summary = data
        .where((value) => value.isFinite)
        .map((value) => value.toStringAsFixed(1))
        .join(', ');

    return Semantics(
      label: summary.isEmpty ? 'Sparkline' : 'Sparkline. $summary',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 0.0;
          final height = constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : 0.0;
          return CustomPaint(
            size: Size(width, height),
            painter: _SparklinePainter(
              data: data,
              color: lineColor,
              lineWidth: lineWidth.isFinite && lineWidth > 0 ? lineWidth : 0.0,
            ),
          );
        },
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final List<double> data;
  final Color color;
  final double lineWidth;

  _SparklinePainter({
    required this.data,
    required this.color,
    required this.lineWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;

    final paint = Paint()
      ..color = color
      ..strokeWidth = lineWidth
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..style = PaintingStyle.fill
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color.withValues(alpha: 0.3), color.withValues(alpha: 0.0)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final path = Path();
    final fillPath = Path();

    final values = data.where((value) => value.isFinite).toList();
    if (values.length < 2) return;
    final maxVal = values.reduce((a, b) => a > b ? a : b);
    final minVal = values.reduce((a, b) => a < b ? a : b);
    final range = (maxVal - minVal) == 0 ? 1.0 : (maxVal - minVal);

    final widthStep = size.width / (values.length - 1);

    for (int i = 0; i < values.length; i++) {
      final x = i * widthStep;
      final y = size.height - ((values[i] - minVal) / range) * size.height;

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }

      if (i == values.length - 1) {
        fillPath.lineTo(x, size.height);
        fillPath.close();
      }
    }

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.data != data ||
        oldDelegate.color != color ||
        oldDelegate.lineWidth != lineWidth;
  }
}
