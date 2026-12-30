import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A determinate progress ring: a [color] arc over a faint track, sized to
/// [size] with a round-capped [strokeWidth] (clamped to half the ring),
/// sweeping from 0 to [progress] over 800 ms with an ease-out-cubic curve
/// (frozen under reduced motion so the value still reads).
///
/// [progress] is asserted in 0-1 and NaN degrades to 0; [color] defaults to
/// the theme's primary and [backgroundColor] to a half-alpha surface
/// container. [centerChild] is centered inside the ring with bold title
/// styling. Screen readers hear [semanticLabel] (default "NN% complete")
/// with the percentage as the value.
class SbProgressRing extends StatelessWidget {
  /// Completion fraction from 0.0 to 1.0; must be in range.
  final double progress;

  /// Diameter of the ring; defaults to 64.
  final double size;

  /// Thickness of the ring; defaults to 6 and is clamped to half the
  /// diameter.
  final double strokeWidth;

  /// Color of the progress arc; defaults to the theme's primary.
  final Color? color;

  /// Color of the track; defaults to a half-alpha surface container.
  final Color? backgroundColor;

  /// Optional widget (e.g. a percentage) centered in the ring.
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
