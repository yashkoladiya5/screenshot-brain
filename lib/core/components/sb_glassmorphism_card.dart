import 'package:flutter/material.dart';
import 'dart:ui';
import '../design/tokens.dart';

class SbGlassmorphismCard extends StatelessWidget {
  final Widget child;
  final double blurSigma;
  final double opacity;
  final Color? color;
  final double borderRadius;
  final Border? border;
  final EdgeInsetsGeometry padding;
  final double? width;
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
