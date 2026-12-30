import 'package:flutter/material.dart';
import 'dart:math' as math;

/// One bar of an [SbBarChart3D]: a [label] under the bar, a [value] shown
/// above it and determining its height, and an optional [color] (defaults
/// to the theme's primary).
class SbBarChart3DData {
  /// Caption shown beneath the bar.
  final String label;

  /// Numeric value; non-finite values are treated as zero.
  final double value;

  /// Base color of the bar; the top and side faces are lightened and
  /// darkened from it.
  final Color? color;

  const SbBarChart3DData({
    required this.label,
    required this.value,
    this.color,
  });
}

/// A 3D bar chart: each [SbBarChart3DData] bar grows in over 1 s with an
/// elastic overshoot while keeping its base anchored, painted as a cuboid
/// with lighter top and darker side faces, a rounded value label above and
/// its caption below.
///
/// Bar heights are [value] / [maxValue] clamped to 0-1 (a non-positive or
/// non-finite [maxValue] falls back to 1; non-finite [height], [barWidth] or
/// [depth] render as zero). The grow-in is instant under reduced motion. The
/// chart is announced to screen readers as "Bar chart." plus "label value"
/// pairs.
class SbBarChart3D extends StatelessWidget {
  /// The bars, laid out evenly from left to right.
  final List<SbBarChart3DData> data;

  /// Height of the whole chart including labels; defaults to 250.
  final double height;

  /// Value mapped to a full-height bar; must be positive to scale properly.
  final double maxValue;

  /// Width of each bar's front face; defaults to 40.
  final double barWidth;

  /// Depth of the 3D extrusion; defaults to 15.
  final double depth;

  const SbBarChart3D({
    super.key,
    required this.data,
    this.height = 250.0,
    required this.maxValue,
    this.barWidth = 40.0,
    this.depth = 15.0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final safeHeight = height.isFinite && height > 0 ? height : 0.0;
    final safeMax = maxValue.isFinite && maxValue > 0 ? maxValue : 1.0;
    final safeBarWidth = barWidth.isFinite && barWidth > 0 ? barWidth : 0.0;
    final safeDepth = depth.isFinite && depth > 0 ? depth : 0.0;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final summary = data
        .map((item) {
          final value = item.value.isFinite ? item.value : 0.0;
          return '${item.label} ${value.toStringAsFixed(0)}';
        })
        .join(', ');

    return Semantics(
      label: 'Bar chart. $summary',
      child: SizedBox(
        height: safeHeight,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: data.map((item) {
            final value = item.value.isFinite ? item.value : 0.0;
            final percentage = (value / safeMax).clamp(0.0, 1.0);
            final barHeight =
                percentage * (safeHeight > 40 ? safeHeight - 40 : 0.0);

            final baseColor = item.color ?? theme.colorScheme.primary;

            return Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Value label
                Text(
                  value.toStringAsFixed(0),
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),

                // 3D Bar
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: barHeight),
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 1000),
                  // Elastic overshoot grow-in. The layout box stays at its final
                  // size while the painter animates, so the bounce renders
                  // without overflowing the surrounding Column.
                  curve: Curves.elasticOut,
                  builder: (context, val, child) {
                    return SizedBox(
                      width: safeBarWidth + safeDepth,
                      height: math.max(0.0, barHeight + safeDepth),
                      child: CustomPaint(
                        painter: _Bar3DPainter(
                          color: baseColor,
                          barWidth: safeBarWidth,
                          barHeight: val,
                          fullBarHeight: barHeight,
                          depth: safeDepth,
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 8),
                // Bottom label
                Text(
                  item.label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _Bar3DPainter extends CustomPainter {
  final Color color;
  final double barWidth;
  final double barHeight;
  final double fullBarHeight;
  final double depth;

  _Bar3DPainter({
    required this.color,
    required this.barWidth,
    required this.barHeight,
    this.fullBarHeight = 0.0,
    required this.depth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (barHeight <= 0) return;

    // Keep the bar's bottom anchored to the box bottom while the animated
    // height bounces above/below the final value (elastic overshoot).
    canvas.save();
    canvas.translate(
      0,
      (fullBarHeight - barHeight).clamp(-size.height, size.height),
    );

    // Calculate darker/lighter shades
    final hsl = HSLColor.fromColor(color);
    final topColor = hsl
        .withLightness((hsl.lightness + 0.15).clamp(0.0, 1.0))
        .toColor();
    final rightColor = hsl
        .withLightness((hsl.lightness - 0.15).clamp(0.0, 1.0))
        .toColor();

    // 1. Front Face
    final frontPaint = Paint()..color = color;
    final frontRect = Rect.fromLTWH(0, depth, barWidth, barHeight);
    canvas.drawRect(frontRect, frontPaint);

    // 2. Top Face
    final topPaint = Paint()..color = topColor;
    final topPath = Path()
      ..moveTo(0, depth)
      ..lineTo(depth, 0)
      ..lineTo(barWidth + depth, 0)
      ..lineTo(barWidth, depth)
      ..close();
    canvas.drawPath(topPath, topPaint);

    // 3. Right Face
    final rightPaint = Paint()..color = rightColor;
    final rightPath = Path()
      ..moveTo(barWidth, depth)
      ..lineTo(barWidth + depth, 0)
      ..lineTo(barWidth + depth, barHeight)
      ..lineTo(barWidth, barHeight + depth)
      ..close();
    canvas.drawPath(rightPath, rightPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _Bar3DPainter oldDelegate) {
    return oldDelegate.barHeight != barHeight ||
        oldDelegate.fullBarHeight != fullBarHeight ||
        oldDelegate.barWidth != barWidth ||
        oldDelegate.depth != depth ||
        oldDelegate.color != color;
  }
}
