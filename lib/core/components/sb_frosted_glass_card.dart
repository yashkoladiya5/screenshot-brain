import 'package:flutter/material.dart';
import 'dart:ui';

/// A frosted-glass panel: [child] sits on a [baseColor] tint with a
/// diagonal light-to-dark gradient and a 1.5 px border, over a backdrop
/// blurred by [blur] sigma.
///
/// When [respectAccessibility] is true (default) and reduced motion is on,
/// or when [blur] is zero/non-finite, the backdrop blur is skipped for a
/// plain tinted container (a zero-sigma blur would still allocate an
/// expensive save layer). [opacity] is clamped to 0-1 (non-finite falls back
/// to 0.2); [width] defaults to infinity and a non-finite or non-positive
/// size collapses to zero. [borderRadius] defaults to a 16 px radius.
class SbFrostedGlassCard extends StatelessWidget {
  /// The content shown on the glass.
  final Widget child;

  /// Panel width; defaults to the incoming width constraint.
  final double width;

  /// Panel height; defaults to 200.
  final double height;

  /// Backdrop blur strength in sigma; defaults to 15, zero disables it.
  final double blur;

  /// Tint opacity from 0 to 1; defaults to 0.2.
  final double opacity;

  /// Corner radius; defaults to a 16 px circular radius.
  final BorderRadius? borderRadius;

  /// Border drawn around the panel; defaults to a 1.5 px white border.
  final Border? border;

  /// Tint color of the glass; defaults to white.
  final Color baseColor;

  /// Falls back to a solid tint when the platform asks for reduced motion
  /// or transparency, instead of paying for a full-screen blur.
  final bool respectAccessibility;

  const SbFrostedGlassCard({
    super.key,
    required this.child,
    this.width = double.infinity,
    this.height = 200.0,
    this.blur = 15.0,
    this.opacity = 0.2,
    this.borderRadius,
    this.border,
    this.baseColor = Colors.white,
    this.respectAccessibility = true,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveBorderRadius = borderRadius ?? BorderRadius.circular(16.0);
    final sigma = blur.isFinite && blur > 0 ? blur : 0.0;
    final alpha = opacity.isFinite ? opacity.clamp(0.0, 1.0) : 0.2;
    final topAlpha = (alpha + 0.1).clamp(0.0, 1.0);
    final bottomAlpha = (alpha - 0.1).clamp(0.0, 1.0);
    // The inner guard used to read `width < 0 ? 0.0 : width`, which let NaN
    // through (NaN < 0 is false) into the glass box.
    final safeWidth = width.isFinite
        ? (width > 0 ? width : 0.0)
        : double.infinity;
    final safeHeight = height.isFinite && height > 0 ? height : 0.0;
    final reduce =
        respectAccessibility &&
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (reduce) {
      return Container(
        width: safeWidth,
        height: safeHeight,
        decoration: BoxDecoration(
          color: baseColor.withValues(alpha: alpha),
          borderRadius: effectiveBorderRadius,
          border: border ?? Border.all(color: Colors.white24, width: 1.5),
        ),
        child: child,
      );
    }

    // A zero sigma still allocates the expensive backdrop save layer for a
    // no-op blur; render the plain tinted surface instead.
    if (sigma <= 0) {
      return Container(
        width: safeWidth,
        height: safeHeight,
        decoration: BoxDecoration(
          color: baseColor.withValues(alpha: alpha),
          borderRadius: effectiveBorderRadius,
          border: border ?? Border.all(color: Colors.white24, width: 1.5),
        ),
        child: child,
      );
    }

    return ClipRRect(
      borderRadius: effectiveBorderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: Container(
          width: safeWidth,
          height: safeHeight,
          decoration: BoxDecoration(
            color: baseColor.withValues(alpha: alpha),
            borderRadius: effectiveBorderRadius,
            border:
                border ??
                Border.all(
                  color: Colors.white.withValues(alpha: 0.2),
                  width: 1.5,
                ),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                baseColor.withValues(alpha: topAlpha),
                baseColor.withValues(alpha: bottomAlpha),
              ],
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
