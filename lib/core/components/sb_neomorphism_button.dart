import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A neomorphic button: [child] sits on a [backgroundColor] tile whose
/// light/dark shadows (derived from the base color's HSL lightness) extrude
/// it out of the surface, with a subtle gradient bulge on top.
///
/// Pressing drops the shadows to a soft inset-like state, translates the
/// tile by a quarter of the depth and flips the gradient, animating over
/// 150 ms with an ease-out-cubic curve (instantly under reduced motion);
/// tapping invokes [onPressed]. [depth] is clamped to 0-40 and the corner
/// radius to half the [size] (non-finite geometry collapses to zero).
/// Screen readers see a button labelled "Button".
class SbNeomorphismButton extends StatefulWidget {
  /// The content centered on the tile.
  final Widget child;

  /// Invoked when the button is released after a press.
  final VoidCallback onPressed;

  /// Side length of the square tile; defaults to 80.
  final double size;

  /// Corner radius; defaults to [SBRadius.xl] and clamps to half [size].
  final double borderRadius;

  /// Base color of the tile, from which both shadows are derived; defaults
  /// to the classic light grey.
  final Color backgroundColor;

  /// Shadow depth in pixels; defaults to 10 and is clamped to 0-40.
  final double depth;

  const SbNeomorphismButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.size = 80.0,
    this.borderRadius = SBRadius.xl,
    this.backgroundColor = const Color(0xFFE0E5EC), // Typical neomorphic base color
    this.depth = 10.0,
  });

  @override
  State<SbNeomorphismButton> createState() => _SbNeomorphismButtonState();
}

class _SbNeomorphismButtonState extends State<SbNeomorphismButton> {
  bool _isPressed = false;

  void _onTapDown(TapDownDetails details) {
    setState(() {
      _isPressed = true;
    });
  }

  void _onTapUp(TapUpDetails details) {
    setState(() {
      _isPressed = false;
    });
    widget.onPressed();
  }

  void _onTapCancel() {
    setState(() {
      _isPressed = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Generate light and dark shadow colors based on the background color
    // A true neomorphic design requires a very specific color math to look physical

    // Convert to HSL for safer lightness manipulation
    final HSLColor hsl = HSLColor.fromColor(widget.backgroundColor);

    // Non-finite geometry produced NaN shadows and a blank button.
    final size = widget.size.isFinite && widget.size > 0 ? widget.size : 0.0;
    final depth = widget.depth.isFinite ? widget.depth.clamp(0.0, 40.0) : 0.0;
    final radius = widget.borderRadius.isFinite
        ? widget.borderRadius.clamp(0.0, size / 2)
        : 0.0;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    // Light shadow (highlight) is lighter than base
    final Color lightShadow = hsl.withLightness((hsl.lightness + 0.15).clamp(0.0, 1.0)).toColor();
    // Dark shadow is darker than base
    final Color darkShadow = hsl.withLightness((hsl.lightness - 0.15).clamp(0.0, 1.0)).toColor();

    return Semantics(
      button: true,
      label: 'Button',
      excludeSemantics: true,
      onTap: widget.onPressed,
      child: GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: AnimatedContainer(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 150),
        curve: Curves.easeOutCubic,
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: widget.backgroundColor,
          borderRadius: BorderRadius.circular(radius),
          // The magic of neomorphism happens here in the shadows
          boxShadow: _isPressed
              ? [
                  // Inner shadow effect when pressed (simulated by inset in Flutter, usually requires custom paint or packages,
                  // but we can approximate a "flat" pressed state by dropping the outer shadows and adding a slight dark border/inner glow)
                  BoxShadow(
                    color: darkShadow.withValues(alpha: 0.5),
                    offset: Offset(depth / 2, depth / 2),
                    blurRadius: depth,
                  ),
                  BoxShadow(
                    color: Colors.transparent, // Flutter doesn't natively support inset shadows easily
                    offset: Offset(-depth / 2, -depth / 2),
                    blurRadius: depth,
                  ),
                ]
              : [
                  // Extruded effect when not pressed
                  BoxShadow(
                    color: darkShadow,
                    offset: Offset(depth, depth),
                    blurRadius: depth * 2,
                  ),
                  BoxShadow(
                    color: lightShadow,
                    offset: Offset(-depth, -depth),
                    blurRadius: depth * 2,
                  ),
                ],
          // Apply a subtle gradient to enhance the 3D bulge
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: _isPressed
              ? [
                  darkShadow.withValues(alpha: 0.1),
                  lightShadow.withValues(alpha: 0.1),
                ]
              : [
                  lightShadow.withValues(alpha: 0.5),
                  darkShadow.withValues(alpha: 0.2),
                ],
          ),
        ),
        // Translate slightly when pressed to sell the physical push
        transform: Matrix4.translationValues(
          _isPressed ? depth / 4 : 0.0,
          _isPressed ? depth / 4 : 0.0,
          0.0
        ),
        child: Center(
          child: widget.child,
        ),
      ),
      ),
    );
  }
}
