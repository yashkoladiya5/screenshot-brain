import 'package:flutter/material.dart';
import 'dart:ui';

class SbFrostedGlassCard extends StatelessWidget {
  final Widget child;
  final double width;
  final double height;
  final double blur;
  final double opacity;
  final BorderRadius? borderRadius;
  final Border? border;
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
