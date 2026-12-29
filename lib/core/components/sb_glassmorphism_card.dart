import 'package:flutter/material.dart';
import 'dart:ui';
import '../design/tokens.dart';

/// A frosted-glass card: a translucent [color] surface with a Gaussian
/// [BackdropFilter] blur behind it, a subtle white edge and a soft shadow.
///
/// When [blurSigma] collapses to zero (non-finite or non-positive input)
/// the expensive backdrop save-layer is skipped and the plain tinted
/// surface is rendered instead. [opacity] is clamped to `0..1` (non-finite
/// falls back to the default), [borderRadius] squares on bad input, and a
/// negative or non-finite [width]/[height] collapses or unsets that side.
class SbGlassmorphismCard extends StatelessWidget {
  /// The card's content.
  final Widget child;

  /// The background blur strength; defaults to `10`.
  final double blurSigma;

  /// The surface's opacity; defaults to `0.2`.
  final double opacity;

  /// The surface tint; defaults to `colorScheme.surface`.
  final Color? color;

  /// The corner radius; defaults to [SBRadius.xl].
  final double borderRadius;

  /// The edge border; defaults to a 1.5 px 20% alpha white ring.
  final Border? border;

  /// Inner padding; defaults to [SBSpacing.lg] on all sides.
  final EdgeInsetsGeometry padding;

  /// The card's width; when null (or non-finite) no width constraint is
  /// applied. A negative finite value collapses to zero width.
  final double? width;

  /// The card's height; when null (or non-finite) no height constraint is
  /// applied. A negative finite value collapses to zero height.
  final double? height;

  const SbGlassmorphismCard({
    super.key,
    required this.child,
    this.blurSigma = 10.0,
    this.opacity = 0.2,
    this.color,
    this.borderRadius = SBRadius.xl,
    this.border,
    this.padding = const EdgeInsets.all(SBSpacing.lg),
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cardColor = color ?? theme.colorScheme.surface;
    final sigma = blurSigma.isFinite && blurSigma > 0 ? blurSigma : 0.0;
    final alpha = opacity.isFinite ? opacity.clamp(0.0, 1.0) : 0.2;
    final radius = borderRadius.isFinite && borderRadius > 0
        ? borderRadius
        : 0.0;
    final safeWidth = width != null && width!.isFinite
        ? (width! < 0 ? 0.0 : width)
        : null;
    final safeHeight = height != null && height!.isFinite
        ? (height! < 0 ? 0.0 : height)
        : null;

    // A zero sigma still allocates the expensive backdrop save layer for a
    // no-op blur; render the plain tinted surface instead.
    if (sigma <= 0) {
      return Container(
        width: safeWidth,
        height: safeHeight,
        padding: padding,
        decoration: BoxDecoration(
          color: cardColor.withValues(alpha: alpha),
          borderRadius: BorderRadius.circular(radius),
          border:
              border ??
              Border.all(
                color: Colors.white.withValues(alpha: 0.2),
                width: 1.5,
              ),
          boxShadow: [
            BoxShadow(
              color: theme.colorScheme.shadow.withValues(alpha: 0.1),
              blurRadius: 24,
              spreadRadius: -12,
            ),
          ],
        ),
        child: child,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: Container(
          width: safeWidth,
          height: safeHeight,
          padding: padding,
          decoration: BoxDecoration(
            color: cardColor.withValues(alpha: alpha),
            borderRadius: BorderRadius.circular(radius),
            border:
                border ??
                Border.all(
                  color: Colors.white.withValues(alpha: 0.2),
                  width: 1.5,
                ),
            boxShadow: [
              BoxShadow(
                color: theme.colorScheme.shadow.withValues(alpha: 0.1),
                blurRadius: 24,
                spreadRadius: -12,
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
