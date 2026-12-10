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
    final radius = borderRadius < 0 ? 0.0 : borderRadius;
    final safeWidth = width != null && width! < 0 ? 0.0 : width;
    final safeHeight = height != null && height! < 0 ? 0.0 : height;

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
                color: Colors.black.withValues(alpha: 0.1),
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
