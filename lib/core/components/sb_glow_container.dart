import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbGlowContainer extends StatelessWidget {
  final Widget child;
  final Color? glowColor;
  final double blurRadius;
  final double spreadRadius;
  final BorderRadiusGeometry? borderRadius;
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
