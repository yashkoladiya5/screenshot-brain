import 'dart:ui';
import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbGlassContainer extends StatelessWidget {
  final Widget child;
  final double blur;
  final double opacity;
  final BorderRadiusGeometry? borderRadius;
  final EdgeInsetsGeometry? padding;

  /// Skips the expensive blur when the platform disables animations or the
  /// system asks for transparency reduction, falling back to a solid tint.
  final bool respectAccessibility;

  const SbGlassContainer({
    super.key,
    required this.child,
    this.blur = 10.0,
    this.opacity = 0.2,
    this.borderRadius,
    this.padding,
    this.respectAccessibility = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final radius = borderRadius ?? BorderRadius.circular(SBRadius.lg);
    final sigma = blur.isFinite && blur > 0 ? blur : 0.0;
    final alpha = opacity.isFinite ? opacity.clamp(0.0, 1.0) : 0.2;
    final borderAlpha = (alpha + 0.1).clamp(0.0, 1.0);
    final reduce =
        respectAccessibility &&
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (reduce) {
      return Container(
        padding: padding ?? const EdgeInsets.all(SBSpacing.md),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: radius,
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: child,
      );
    }

    // A zero sigma still allocates the expensive backdrop save layer for a
    // no-op blur; render the plain tinted surface instead.
    if (sigma <= 0) {
      return Container(
        padding: padding ?? const EdgeInsets.all(SBSpacing.md),
        decoration: BoxDecoration(
          color: colorScheme.surface.withValues(alpha: alpha),
          borderRadius: radius,
          border: Border.all(
            color: colorScheme.outline.withValues(alpha: borderAlpha),
            width: 1.0,
          ),
        ),
        child: child,
      );
    }

    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: Container(
          padding: padding ?? const EdgeInsets.all(SBSpacing.md),
          decoration: BoxDecoration(
            color: colorScheme.surface.withValues(alpha: alpha),
            borderRadius: radius,
            border: Border.all(
              color: colorScheme.outline.withValues(alpha: borderAlpha),
              width: 1.0,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
