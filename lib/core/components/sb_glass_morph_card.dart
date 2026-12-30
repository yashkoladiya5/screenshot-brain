import 'package:flutter/material.dart';
import 'dart:ui' as ui;
import '../design/tokens.dart';

/// A glassmorphism card: [child] sits on a [backgroundColor]-derived
/// diagonal gradient with a [borderColor] stroke at [borderWidth], over a
/// backdrop blurred by [blurSigma] and inside a soft rounded shadow when
/// [enableShadow] is true.
///
/// The gradient's leading stop is [backgroundColor] at 1.8x alpha (clamped)
/// so the fill actually paints (a hardcoded white glow would override the
/// color), and the card clips its blur to [borderRadius]. Non-finite or
/// non-positive geometry sanitises safely: [width] becomes 0 (or infinity
/// when non-finite), while [height], [borderRadius], [blurSigma] and
/// [borderWidth] render as zero.
class SbGlassMorphCard extends StatelessWidget {
  /// The content shown on the card.
  final Widget child;

  /// Card width; defaults to the incoming width constraint.
  final double width;

  /// Card height; defaults to 200.
  final double height;

  /// Corner radius of the card and its clip; defaults to [SBRadius.lg].
  final double borderRadius;

  /// Backdrop blur strength in sigma; defaults to 15.
  final double blurSigma;

  /// Base fill of the gradient; defaults to 20% white.
  final Color backgroundColor;

  /// Color of the 1 px border; defaults to 40% white.
  final Color borderColor;

  /// Thickness of the border; defaults to 1.
  final double borderWidth;

  /// Whether to draw the soft drop shadow; defaults to true.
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
