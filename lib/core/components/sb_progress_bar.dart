import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A determinate progress bar: a fully rounded track of [height] filled by
/// a [color] bar whose width tracks [progress] (asserted 0-1; NaN degrades
/// to 0 since the assert lets NaN through).
///
/// With [animated] (default true) width changes glide over
/// [SBAnimations.normal] with an ease-out curve, frozen under reduced motion
/// so progress still reads without motion; false snaps instantly. Colors
/// default to the theme's primary and surface container. Screen readers hear
/// [semanticLabel] (default "NN% complete") with the percentage as the
/// value. A non-finite or non-positive [height] renders as zero.
class SbProgressBar extends StatelessWidget {
  /// Completion fraction from 0.0 to 1.0; must be in range.
  final double progress;

  /// Height of the bar; defaults to 8.
  final double height;

  /// Color of the filled bar; defaults to the theme's primary.
  final Color? color;

  /// Color of the track; defaults to the theme's surface container.
  final Color? backgroundColor;

  /// Animates width changes instead of snapping.
  final bool animated;

  /// Accessibility label; defaults to `NN% complete`.
  final String? semanticLabel;

  const SbProgressBar({
    super.key,
    required this.progress,
    this.height = 8.0,
    this.color,
    this.backgroundColor,
    this.animated = true,
    this.semanticLabel,
  }) : assert(progress >= 0.0 && progress <= 1.0);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final activeColor = color ?? colorScheme.primary;
    final bgColor = backgroundColor ?? colorScheme.surfaceContainerHighest;

    // NaN slips through both the constructor assert (NaN comparisons are
    // false) and clamp, then crashes AnimatedFractionallySizedBox.
    final value = progress.isFinite ? progress.clamp(0.0, 1.0) : 0.0;
    // A negative height asserts inside Container; a responsive layout can
    // compute one while its slot is collapsing.
    final trackHeight = height.isFinite && height > 0 ? height : 0.0;
    final percent = (value * 100).round();
    final duration = animated
        ? SBAnimations.respectReducedMotion(context, SBAnimations.normal)
        : Duration.zero;
    return Semantics(
      label: semanticLabel ?? '$percent% complete',
      value: '$percent%',
      child: Container(
        height: trackHeight,
        width: double.infinity,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(SBRadius.full),
        ),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: AnimatedFractionallySizedBox(
            duration: duration,
            curve: SBAnimations.easeOut,
            widthFactor: value,
            heightFactor: 1,
            child: Container(
              decoration: BoxDecoration(
                color: activeColor,
                borderRadius: BorderRadius.circular(SBRadius.full),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
