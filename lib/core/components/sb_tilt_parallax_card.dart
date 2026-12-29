import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A 3D tilt card: the whole card rotates in perspective away from the
/// pointer (mouse hover or drag), while a foreground layer shifts with the
/// tilt to read as floating above the flat [background] layer.
///
/// On pointer exit the tilt eases back to flat with an overshoot curve;
/// under reduced motion the card simply stays flat. [width], [height] and
/// [maxTilt] are sanitized: non-finite or non-positive dimensions collapse
/// to zero (and pointer input is ignored on a zero-sized card), and
/// non-finite [maxTilt] is treated as zero.
class SbTiltParallaxCard extends StatefulWidget {
  /// The flat layer sitting on the card's face.
  final Widget background;

  /// The layer that shifts with the tilt to create depth.
  final Widget foreground;

  /// The card's width; defaults to `300`.
  final double width;

  /// The card's height; defaults to `400`.
  final double height;

  /// The maximum rotation in radians at the card's edges; defaults to
  /// `0.2` and is clamped to `±pi/2`.
  final double maxTilt;

  const SbTiltParallaxCard({
    super.key,
    required this.background,
    required this.foreground,
    this.width = 300.0,
    this.height = 400.0,
    this.maxTilt = 0.2, // Radians
  });

  @override
  State<SbTiltParallaxCard> createState() => _SbTiltParallaxCardState();
}

class _SbTiltParallaxCardState extends State<SbTiltParallaxCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _resetController;
  late Animation<Offset> _resetAnimation;

  // Normalized mouse position: -1.0 to 1.0 (0,0 is center)
  Offset _normalizedPointer = Offset.zero;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _resetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _resetController.addListener(() {
      setState(() {
        _normalizedPointer = _resetAnimation.value;
      });
    });
  }

  @override
  void dispose() {
    _resetController.dispose();
    super.dispose();
  }

  void _onPointerMove(Offset localPosition) {
    if (_reduceMotion) return;
    if (_resetController.isAnimating) {
      _resetController.stop();
    }

    // Convert local pixels to normalized -1.0 to 1.0 space relative to center
    final width = widget.width.isFinite && widget.width > 0
        ? widget.width
        : 0.0;
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    final double centerX = width / 2;
    final double centerY = height / 2;
    // A zero-sized card makes both divisions 0/0; hold the flat state
    // instead of pushing an infinite offset through the matrix.
    if (centerX <= 0 || centerY <= 0) return;

    final double normalizedX = (localPosition.dx - centerX) / centerX;
    final double normalizedY = (localPosition.dy - centerY) / centerY;

    setState(() {
      _normalizedPointer = Offset(
        normalizedX.clamp(-1.0, 1.0),
        normalizedY.clamp(-1.0, 1.0),
      );
    });
  }

  void _onPointerExit() {
    if (_reduceMotion) {
      setState(() => _normalizedPointer = Offset.zero);
      return;
    }
    // Animate smoothly back to flat (0,0)
    _resetAnimation = Tween<Offset>(begin: _normalizedPointer, end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _resetController, curve: Curves.easeOutBack),
        );
    _resetController.forward(from: 0.0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion && _normalizedPointer != Offset.zero) {
      _normalizedPointer = Offset.zero;
    }
  }

  @override
  Widget build(BuildContext context) {
    // The rotation effect (tilt the card away from the mouse)
    // Moving mouse Right (positive X) rotates around Y axis
    // Moving mouse Down (positive Y) rotates around X axis (but negative to tilt away)
    final width = widget.width.isFinite && widget.width > 0
        ? widget.width
        : 0.0;
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    final maxTilt = widget.maxTilt.isFinite
        ? widget.maxTilt.clamp(-math.pi / 2, math.pi / 2)
        : 0.0;
    final double rotateX = -_normalizedPointer.dy * maxTilt;
    final double rotateY = _normalizedPointer.dx * maxTilt;

    // The Parallax effect (foreground shifts opposite to tilt to appear "floating")
    final double parallaxOffset = 20.0;
    final double foregroundDx = _normalizedPointer.dx * parallaxOffset;
    final double foregroundDy = _normalizedPointer.dy * parallaxOffset;

    return MouseRegion(
      onHover: (event) => _onPointerMove(event.localPosition),
      onExit: (_) => _onPointerExit(),
      child: GestureDetector(
        onPanUpdate: (details) => _onPointerMove(details.localPosition),
        onPanEnd: (_) => _onPointerExit(),
        child: SizedBox(
          width: width,
          height: height,
          child: Transform(
            alignment: FractionalOffset.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.002) // Perspective
              ..rotateX(rotateX)
              ..rotateY(rotateY),
            child: Stack(
              clipBehavior: Clip.none,
              fit: StackFit.expand,
              children: [
                // Background Layer (Flat on the card)
                ClipRRect(
                  borderRadius: BorderRadius.circular(20.0),
                  child: widget.background,
                ),

                // Shadow Layer for depth
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20.0),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 20,
                        offset: Offset(
                          -foregroundDx * 0.5,
                          -foregroundDy * 0.5 + 10,
                        ),
                      ),
                    ],
                  ),
                ),

                // Foreground Layer (Shifts dynamically based on tilt)
                Positioned.fill(
                  child: Transform.translate(
                    offset: Offset(foregroundDx, foregroundDy),
                    child: widget.foreground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
