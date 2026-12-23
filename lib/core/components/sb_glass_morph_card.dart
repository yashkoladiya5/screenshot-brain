import 'package:flutter/material.dart';
import 'dart:ui' as ui;
import '../design/tokens.dart';

class SbGlassMorphCard extends StatelessWidget {
  final Widget child;
  final double width;
  final double height;
  final double borderRadius;
  final double blurSigma;
  final Color backgroundColor;
  final Color borderColor;
  final double borderWidth;
  final bool enableShadow;

  const SbGlassMorphCard({
    super.key,
    required this.child,
    this.width = double.infinity,
    this.height = 200.0,
    this.borderRadius = SBRadius.lg,
    this.blurSigma = 15.0,
    this.backgroundColor = const Color(0x33FFFFFF), // Highly transparent white
    this.borderColor = const Color(0x66FFFFFF),
    this.borderWidth = 1.0,
    this.enableShadow = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final safeWidth = width.isFinite
        ? (width < 0 ? 0.0 : width)
        : double.infinity;
    final safeHeight = height.isFinite && height > 0 ? height : 0.0;
    final radius = borderRadius.isFinite && borderRadius > 0
        ? borderRadius
        : 0.0;
    final sigma = blurSigma.isFinite && blurSigma > 0 ? blurSigma : 0.0;
    final stroke = borderWidth.isFinite && borderWidth > 0 ? borderWidth : 0.0;
    return Container(
      width: safeWidth,
      height: safeHeight,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: enableShadow
            ? [
                BoxShadow(
                  color: theme.colorScheme.shadow.withValues(alpha: 0.1),
                  blurRadius: 20,
                  spreadRadius: -5,
                  offset: const Offset(0, 10),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 1. The Blur Effect
            BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
              child: Container(color: Colors.transparent),
            ),

            // 2. The Semi-Transparent Background and Content
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(color: borderColor, width: stroke),
                // The gradient used to hardcode white over the `color`, and
                // BoxDecoration ignores `color` whenever a gradient is set —
                // so [backgroundColor] never reached the screen. The glow is
                // now derived from it: the parameter actually paints.
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    backgroundColor.withValues(
                      alpha: (backgroundColor.a * 1.8).clamp(0.0, 1.0),
                    ),
                    backgroundColor,
                  ],
                ),
              ),
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}
