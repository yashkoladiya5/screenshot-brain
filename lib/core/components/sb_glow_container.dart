import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A container that paints a soft [BoxShadow] glow around its rounded
/// surface, tweening between glowing and plain states when [isGlowing] or
/// [intensity] changes.
///
/// The tween honours the platform's reduced-motion setting (via
/// [SBAnimations.respectReducedMotion]) and can be switched off entirely
/// with [animate] for lists where many simultaneous animations would cost
/// frames. Geometry inputs are sanitized: a non-finite [intensity] falls
/// back to the default, and non-positive or non-finite [blurRadius] /
/// [spreadRadius] collapse to zero.
class SbGlowContainer extends StatelessWidget {
  /// The container's content.
  final Widget child;

  /// The glow's color; defaults to `colorScheme.primary`.
  final Color? glowColor;

  /// The shadow's blur radius; defaults to `20`.
  final double blurRadius;

  /// The shadow's spread radius; defaults to `4`.
  final double spreadRadius;

  /// The container's corner radius; defaults to [SBRadius.lg].
  final BorderRadiusGeometry? borderRadius;

  /// Whether the glow shadow is painted; when false the container is plain.
  final bool isGlowing;

  /// Glow strength multiplier, 0..1. Defaults to 0.6 like the original.
  final double intensity;

  /// Inner padding applied inside the glowing surface.
  final EdgeInsetsGeometry? padding;

  /// Whether the glow should tween between states; disable for lists where
  /// dozens of simultaneous implicit animations would cost frames.
  final bool animate;

  /// Transition duration when [animate] is true.
  final Duration duration;

  const SbGlowContainer({
    super.key,
    required this.child,
    this.glowColor,
    this.blurRadius = 20.0,
    this.spreadRadius = 4.0,
    this.borderRadius,
    this.isGlowing = true,
    this.intensity = 0.6,
    this.padding,
    this.animate = true,
    this.duration = const Duration(milliseconds: 300),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = glowColor ?? theme.colorScheme.primary;
    final radius = borderRadius ?? BorderRadius.circular(SBRadius.lg);
    final safeDuration = duration.isNegative ? Duration.zero : duration;
    final effectiveDuration = animate
        ? SBAnimations.respectReducedMotion(context, safeDuration)
        : Duration.zero;
    final alpha = intensity.isFinite ? intensity.clamp(0.0, 1.0) : 0.6;
    final blur = blurRadius.isFinite && blurRadius > 0 ? blurRadius : 0.0;
    final spread = spreadRadius.isFinite && spreadRadius > 0
        ? spreadRadius
        : 0.0;
    final decoration = BoxDecoration(
      borderRadius: radius,
      boxShadow: isGlowing
          ? [
              BoxShadow(
                color: color.withValues(alpha: alpha),
                blurRadius: blur,
                spreadRadius: spread,
              ),
            ]
          : const <BoxShadow>[],
    );

    return AnimatedContainer(
      duration: effectiveDuration,
      curve: Curves.easeInOut,
      padding: padding,
      decoration: decoration,
      child: child,
    );
  }
}
