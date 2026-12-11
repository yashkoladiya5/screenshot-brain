import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbProgressRing extends StatelessWidget {
  final double progress; // 0.0 to 1.0
  final double size;
  final double strokeWidth;
  final Color? color;
  final Color? backgroundColor;
  final Widget? centerChild;

  /// Accessibility label; defaults to `NN% complete`.
  final String? semanticLabel;

  const SbProgressRing({
    super.key,
    required this.progress,
    this.size = 64.0,
    this.strokeWidth = 6.0,
    this.color,
    this.backgroundColor,
    this.centerChild,
    this.semanticLabel,
  }) : assert(progress >= 0.0 && progress <= 1.0);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final fgColor = color ?? colorScheme.primary;
    final bgColor =
        backgroundColor ??
        colorScheme.surfaceContainerHighest.withValues(alpha: 0.5);
    final safeProgress = progress.isFinite ? progress.clamp(0.0, 1.0) : 0.0;
    final percent = (safeProgress * 100).round();
    // Negative/non-finite geometry asserts in SizedBox, and a stroke wider
    // than the ring leaves a negative paint radius (an empty render).
    final ringSize = size.isFinite && size > 0 ? size : 0.0;
    final stroke = strokeWidth.isFinite && strokeWidth > 0
        ? strokeWidth.clamp(0.0, ringSize / 2)
        : 0.0;
    final duration = SBAnimations.respectReducedMotion(
      context,
      const Duration(milliseconds: 800),
    );

    return Semantics(
      label: semanticLabel ?? '$percent% complete',
      value: '$percent%',
      child: SizedBox(
        width: ringSize,
        height: ringSize,
        child: Stack(
          alignment: Alignment.center,
          fit: StackFit.expand,
          children: [
            CircularProgressIndicator(
              value: 1.0,
              strokeWidth: stroke,
              color: bgColor,
            ),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.0, end: safeProgress),
              duration: duration,
              curve: Curves.easeOutCubic,
              builder: (context, value, child) {
                return CircularProgressIndicator(
                  value: value,
                  strokeWidth: stroke,
                  color: fgColor,
                  strokeCap: StrokeCap.round,
                );
              },
            ),
            if (centerChild != null)
              Center(
                child: DefaultTextStyle(
                  style:
                      theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ) ??
                      const TextStyle(),
                  child: centerChild!,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
