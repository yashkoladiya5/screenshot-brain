import 'package:flutter/material.dart';
import '../design/tokens.dart';

class Sb3dButton extends StatefulWidget {
  final VoidCallback onPressed;
  final Widget child;
  final Color color;
  final Color shadowColor;
  final double height;
  final double width;
  final double borderRadius;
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
