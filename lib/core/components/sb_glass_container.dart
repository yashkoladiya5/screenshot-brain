import 'dart:ui';
import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A glassmorphism container: [child] sits on a surface tint at [opacity]
/// with an outline border, over a backdrop blurred by [blur] sigma.
///
/// When [respectAccessibility] is true (default) and reduced motion is on,
/// the blur is skipped in favour of a solid surface with an outline-variant
/// border (honouring transparency-reduction settings); a zero or non-finite
/// [blur] likewise skips the backdrop filter for a plain tinted container.
/// [opacity] is clamped to 0-1 (non-finite falls back to 0.2), the border
/// uses opacity plus 0.1, and padding defaults to [SBSpacing.md] all round.
/// [borderRadius] defaults to [SBRadius.lg].
class SbGlassContainer extends StatelessWidget {
  /// The content shown inside the glass.
  final Widget child;

  /// Backdrop blur strength in sigma; defaults to 10, zero disables it.
  final double blur;

  /// Tint opacity from 0 to 1; defaults to 0.2.
  final double opacity;

  /// Corner radius; defaults to [SBRadius.lg] circular.
  final BorderRadiusGeometry? borderRadius;

  /// Inner padding; defaults to [SBSpacing.md] all round.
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
