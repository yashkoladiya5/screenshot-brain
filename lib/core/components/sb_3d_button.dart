import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A chunky 3D push button: the [child] sits on a top layer that drops
/// [depth] pixels onto a [shadowColor] base while pressed, then springs back
/// on release.
///
/// The drop animates over 50 ms (instantly under reduced motion) and the
/// whole widget is exposed to screen readers as a button whose tap invokes
/// [onPressed]. Negative [height], [width], [depth] or [borderRadius] values
/// are clamped to zero instead of asserting.
class Sb3dButton extends StatefulWidget {
  /// Called when the button is released after a press.
  final VoidCallback onPressed;

  /// The label or content centered on the top layer.
  final Widget child;

  /// Fill color of the top layer.
  final Color color;

  /// Fill color of the base layer revealed while pressed.
  final Color shadowColor;

  /// Height of each layer; defaults to 56.
  final double height;

  /// Width of the button; defaults to the incoming width constraint.
  final double width;

  /// Corner radius shared by both layers.
  final double borderRadius;

  /// How far the top layer drops when pressed; defaults to 6.
  final double depth;

  const Sb3dButton({
    super.key,
    required this.onPressed,
    required this.child,
    required this.color,
    required this.shadowColor,
    this.height = 56.0,
    this.width = double.infinity,
    this.borderRadius = SBRadius.md,
    this.depth = 6.0,
  });

  @override
  State<Sb3dButton> createState() => _Sb3dButtonState();
}

class _Sb3dButtonState extends State<Sb3dButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // Negative geometry values would assert inside SizedBox/Container; a
    // responsive caller can compute them from a shrinking viewport.
    final height = widget.height < 0 ? 0.0 : widget.height;
    final depth = widget.depth < 0 ? 0.0 : widget.depth;
    final width = widget.width < 0 ? 0.0 : widget.width;
    final radius = widget.borderRadius < 0 ? 0.0 : widget.borderRadius;

    return Semantics(
      button: true,
      onTap: widget.onPressed,
      child: GestureDetector(
        onTapDown: (_) {
          setState(() {
            _isPressed = true;
          });
        },
        onTapUp: (_) {
          setState(() {
            _isPressed = false;
          });
          widget.onPressed();
        },
        onTapCancel: () {
          setState(() {
            _isPressed = false;
          });
        },
        child: SizedBox(
          // Negative width asserted inside the SizedBox
          // (height + depth are already sanitized below).
          width: widget.width.isFinite && widget.width > 0
              ? widget.width
              : 0.0,
          height: height + depth,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              // Shadow / Base Layer
              Container(
                width: width,
                height: height,
                decoration: BoxDecoration(
                  color: widget.shadowColor,
                  borderRadius: BorderRadius.circular(radius),
                ),
              ),

              // Top layer that moves down
              AnimatedPositioned(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 50),
                bottom: _isPressed ? 0 : depth,
                left: 0,
                right: 0,
                child: Container(
                  height: height,
                  decoration: BoxDecoration(
                    color: widget.color,
                    borderRadius: BorderRadius.circular(radius),
                  ),
                  child: Center(child: widget.child),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
