import 'package:flutter/material.dart';
import 'dart:ui';

/// A glassmorphism panel: [child] centered over a backdrop blurred by
/// [blur], a white tint at [opacity] with a 1.5 px white border, and a
/// diagonal white shine gradient for glass depth, all clipped to
/// [borderRadius] (default 16 px).
///
/// [opacity] is clamped to 0-1 (non-finite falls back to 0.2) and [blur] is
/// sanitised to zero when non-finite or non-positive. A negative [width] or
/// [height] renders as zero while non-finite values expand.
class SbGlassmorphismPanel extends StatelessWidget {
  /// The content shown centered on the panel.
  final Widget child;

  /// Panel width; defaults to the incoming width constraint.
  final double width;

  /// Panel height; defaults to the incoming height constraint.
  final double height;

  /// Backdrop blur strength in sigma; defaults to 10.
  final double blur;

  /// White tint opacity from 0 to 1; defaults to 0.2.
  final double opacity;

  /// Corner radius; defaults to a 16 px circular radius.
  final BorderRadius? borderRadius;

  const SbGlassmorphismPanel({
    super.key,
    required this.child,
    this.width = double.infinity,
    this.height = double.infinity,
    this.blur = 10.0,
    this.opacity = 0.2,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveBorderRadius = borderRadius ?? BorderRadius.circular(16.0);
    final sigma = blur.isFinite && blur > 0 ? blur : 0.0;
    final alpha = opacity.isFinite ? opacity.clamp(0.0, 1.0) : 0.2;
    final safeWidth = width.isFinite
        ? (width < 0 ? 0.0 : width)
        : double.infinity;
    final safeHeight = height.isFinite
        ? (height < 0 ? 0.0 : height)
        : double.infinity;

    return ClipRRect(
      borderRadius: effectiveBorderRadius,
      child: SizedBox(
        width: safeWidth,
        height: safeHeight,
        child: Stack(
          children: [
            // Backdrop Filter for the blur effect
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
              child: Container(
                width: safeWidth,
                height: safeHeight,
                decoration: BoxDecoration(
                  borderRadius: effectiveBorderRadius,
                  border: Border.all(
                    color: Colors.white.withValues(
                      alpha: 0.2,
                    ), // Subtle white border
                    width: 1.5,
                  ),
                  // Slight white tint to make the glass visible
                  color: Colors.white.withValues(alpha: alpha),
                ),
              ),
            ),

            // Adding a subtle gradient reflection (shine) to sell the glass look
            Container(
              decoration: BoxDecoration(
                borderRadius: effectiveBorderRadius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.15),
                    Colors.white.withValues(alpha: 0.05),
                  ],
                  stops: const [0.1, 1.0],
                ),
              ),
            ),

            // The content
            Center(child: child),
          ],
        ),
      ),
    );
  }
}
