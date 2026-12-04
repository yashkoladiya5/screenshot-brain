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

    final percent = (progress.clamp(0.0, 1.0) * 100).round();
    return Semantics(
      label: semanticLabel ?? '$percent% complete',
      value: '$percent%',
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CircularProgressIndicator(
              value: progress,
              strokeWidth: strokeWidth,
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
