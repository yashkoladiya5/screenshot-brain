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
  });

  @override
  Widget build(BuildContext context) {
    final effectiveBorderRadius = borderRadius ?? BorderRadius.circular(16.0);
    final sigma = blur.isFinite && blur > 0 ? blur : 0.0;
    final alpha = opacity.isFinite ? opacity.clamp(0.0, 1.0) : 0.2;
    final topAlpha = (alpha + 0.1).clamp(0.0, 1.0);
    final bottomAlpha = (alpha - 0.1).clamp(0.0, 1.0);
    final safeWidth = width < 0 ? 0.0 : width;
    final safeHeight = height < 0 ? 0.0 : height;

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
