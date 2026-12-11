import 'package:flutter/material.dart';

class SbCircleProgress extends StatelessWidget {
  final double progress; // 0.0 to 1.0
  final double size;
  final double strokeWidth;
  final Color? color;
  final Widget? centerChild;

  /// Accessibility label; defaults to `NN% complete`.
  final String? semanticLabel;

  /// Shows the percentage in the centre when no [centerChild] is given.
  final bool showPercentage;

  const SbCircleProgress({
    super.key,
    required this.progress,
    this.size = 48.0,
    this.strokeWidth = 4.0,
    this.color,
    this.centerChild,
    this.semanticLabel,
    this.showPercentage = false,
  }) : assert(progress >= 0.0 && progress <= 1.0);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final progressColor = color ?? colorScheme.primary;
    final bgColor = colorScheme.surfaceContainerHighest.withValues(alpha: 0.3);

    // NaN comparisons pass the constructor assert in release, then crash the
    // progress indicator; normalize before both the value and label.
    final safeProgress = progress.isFinite ? progress.clamp(0.0, 1.0) : 0.0;
    final percent = (safeProgress * 100).round();
    final diameter = size.isFinite && size > 0 ? size : 0.0;
    final stroke = strokeWidth.isFinite && strokeWidth > 0
        ? strokeWidth.clamp(0.0, diameter / 2)
        : 0.0;
    return Semantics(
      label: semanticLabel ?? '$percent% complete',
      value: '$percent%',
      // The optional centre label repeats the announced percentage.
      excludeSemantics: true,
      child: SizedBox(
        width: diameter,
        height: diameter,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CircularProgressIndicator(
              value: safeProgress,
              strokeWidth: stroke,
              backgroundColor: bgColor,
              valueColor: AlwaysStoppedAnimation<Color>(progressColor),
            ),
            if (centerChild != null)
              centerChild!
            else if (showPercentage)
              Text(
                '$percent%',
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
          ],
        ),
      ),
    );
  }
}
