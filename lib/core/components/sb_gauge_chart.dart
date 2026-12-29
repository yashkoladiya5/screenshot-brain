import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A half-circle gauge: an inactive track with an active arc swept from the
/// left, and the percentage (plus an optional [label]) printed in the
/// center.
///
/// The whole widget is announced to screen readers as "label: N%" (or just
/// "N%" without a label), with the painted center text excluded so the
/// value is not announced twice. [value] is clamped to `0..1` (non-finite
/// falls back to `0`), [strokeWidth] is clamped to the gauge's radius, and
/// a non-finite or non-positive [size] collapses the gauge.
class SbGaugeChart extends StatelessWidget {
  /// The gauge's reading in `0.0..1.0`.
  final double value;

  /// The gauge's full-circle width; the box is `size` wide and
  /// `size / 2 + strokeWidth` tall. Defaults to `200`.
  final double size;

  /// The track's stroke width; defaults to `20` and is clamped to at most
  /// half the gauge's width.
  final double strokeWidth;

  /// The active arc's color; defaults to `colorScheme.primary`.
  final Color? activeColor;

  /// The inactive track's color; defaults to
  /// `colorScheme.surfaceContainerHighest`.
  final Color? backgroundColor;

  /// Optional caption printed under the percentage.
  final String? label;

  const SbGaugeChart({
    super.key,
    required this.value,
    this.size = 200.0,
    this.strokeWidth = 20.0,
    this.activeColor,
    this.backgroundColor,
    this.label,
  }) : assert(value >= 0.0 && value <= 1.0);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final active = activeColor ?? colorScheme.primary;
    final bg = backgroundColor ?? colorScheme.surfaceContainerHighest;
    final gaugeSize = size.isFinite && size > 0 ? size : 0.0;
    final stroke = strokeWidth.isFinite && strokeWidth > 0
        ? strokeWidth.clamp(0.0, gaugeSize / 2)
        : 0.0;
    final safeValue = value.isFinite ? value.clamp(0.0, 1.0) : 0.0;
    final percent = (safeValue * 100).round();

    return Semantics(
      label: label == null ? '$percent%' : '$label: $percent%',
      value: '$percent%',
      // The centre percentage/label duplicates the announcement.
      excludeSemantics: true,
      child: SizedBox(
        width: gaugeSize,
        height: gaugeSize / 2 + stroke, // Half circle height + stroke
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            CustomPaint(
              size: Size(gaugeSize, gaugeSize / 2),
              painter: _GaugePainter(
                value: safeValue,
                activeColor: active,
                backgroundColor: bg,
                strokeWidth: stroke,
              ),
            ),
            Padding(
              padding: EdgeInsets.only(bottom: stroke),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    // round(), not toInt(): floating point products like
                    // 0.29 * 100 == 28.999999999999996 would truncate to "28%".
                    '$percent%',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  if (label != null)
                    Text(
                      label!,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double value;
  final Color activeColor;
  final Color backgroundColor;
  final double strokeWidth;

  _GaugePainter({
    required this.value,
    required this.activeColor,
    required this.backgroundColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height);
    final radius = (size.width - strokeWidth) / 2;
    if (radius <= 0 || size.height <= 0) return;

    // Draw background track (Semi-circle from pi to 2pi)
    final bgPaint = Paint()
      ..color = backgroundColor
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi,
      math.pi,
      false,
      bgPaint,
    );

    // Draw active track
    if (value > 0) {
      final sweepAngle = math.pi * value;

      final activePaint = Paint()
        ..color = activeColor
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        math.pi,
        sweepAngle,
        false,
        activePaint,
      );

      // Draw inner glow
      final glowPaint = Paint()
        ..color = activeColor.withValues(alpha: 0.3)
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8.0);

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        math.pi,
        sweepAngle,
        false,
        glowPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) {
    return oldDelegate.value != value ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
