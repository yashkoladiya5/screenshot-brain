import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A perspective-tilted card that follows the pointer (or drag) with a
/// rotation of up to [maxTiltAngle] radians, plus a radial gloss highlight
/// and a drop shadow whose offset tracks the tilt.
///
/// While hovering the card tilts toward the pointer; on exit it eases back
/// flat over 400 ms. Under reduced motion the tilt is skipped entirely and
/// the card stays flat. Non-finite [maxTiltAngle], [borderRadius], [depth],
/// [width] or [height] values are sanitised before use.
class Sb3DCard extends StatefulWidget {
  /// The card content, clipped to [borderRadius].
  final Widget child;

  /// Card width; defaults to 300.
  final double width;

  /// Card height; defaults to 400.
  final double height;

  /// Maximum tilt in radians when the pointer is at a corner; defaults to
  /// 0.2 and is clamped to [0, pi/2].
  final double maxTiltAngle;

  /// Card fill; defaults to the theme's surface color.
  final Color? backgroundColor;

  /// Corner radius of the card and its clipped content.
  final double borderRadius;

  /// Shadow blur and how far the shadow offset tracks the tilt; defaults to
  /// 20.
  final double depth;

  const Sb3DCard({
    super.key,
    required this.child,
    this.width = 300.0,
    this.height = 400.0,
    this.maxTiltAngle = 0.2, // Radians
    this.backgroundColor,
    this.borderRadius = SBRadius.lg,
    this.depth = 20.0,
  });

  @override
  State<Sb3DCard> createState() => _Sb3DCardState();
}

class _Sb3DCardState extends State<Sb3DCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _resetController;
  late Animation<Offset> _resetAnimation;

  Offset _currentPointerPosition = Offset.zero;
  bool _isHovering = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _resetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _resetAnimation = Tween<Offset>(begin: Offset.zero, end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _resetController, curve: Curves.easeOutCubic),
        );

    _resetController.addListener(() {
      if (_resetController.isAnimating) {
        setState(() {
          _currentPointerPosition = _resetAnimation.value;
        });
      }
    });
  }

  @override
  void dispose() {
    _resetController.dispose();
    super.dispose();
  }

  void _onPointerMove(PointerEvent event) {
    if (_reduceMotion) return;
    if (_resetController.isAnimating) {
      _resetController.stop();
    }
    setState(() {
      _isHovering = true;
      _currentPointerPosition = event.localPosition;
    });
  }

  void _onPointerExit(PointerEvent event) {
    setState(() {
      _isHovering = false;
      if (_reduceMotion) {
        _currentPointerPosition = Offset(widget.width / 2, widget.height / 2);
      }
    });
    if (_reduceMotion) return;

    _resetAnimation =
        Tween<Offset>(
          begin: _currentPointerPosition,
          end: Offset(widget.width / 2, widget.height / 2),
        ).animate(
          CurvedAnimation(parent: _resetController, curve: Curves.easeOutCubic),
        );

    _resetController.forward(from: 0.0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = widget.backgroundColor ?? theme.colorScheme.surface;

    // Geometry sanitisation: a NaN tilt fed NaN radians into the transform
    // matrix, a negative radius/depth asserted inside BorderRadius/BoxShadow.
    // A responsive caller computing these from a shrinking viewport hits all
    // three.
    final tilt = widget.maxTiltAngle.isFinite
        ? widget.maxTiltAngle.clamp(0.0, math.pi / 2)
        : 0.2;
    final radius = widget.borderRadius.isFinite && widget.borderRadius > 0
        ? widget.borderRadius
        : 0.0;
    final depth = widget.depth.isFinite && widget.depth > 0 ? widget.depth : 0.0;

    // Default center if not hovering and not animating
    final center = Offset(widget.width / 2, widget.height / 2);
    final activePosition = _isHovering || _resetController.isAnimating
        ? _currentPointerPosition
        : center;

    // Calculate rotation angles
    // Normalize coordinates so center is (0,0), ranging from -1 to 1. A zero
    // or negative width/height made that 0/0 or a sign-flipped division, and
    // NaN survived the clamp below, tilting the card by NaN radians instead
    // of leaving it flat.
    final safeWidth = widget.width.isFinite && widget.width > 0
        ? widget.width
        : 1.0;
    final safeHeight = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 1.0;
    final normalizedX = ((activePosition.dx / safeWidth) * 2) - 1;
    final normalizedY = ((activePosition.dy / safeHeight) * 2) - 1;

    // Clamp values to prevent extreme flipping if pointer goes way outside
    final clampedX = normalizedX.clamp(-1.0, 1.0);
    final clampedY = normalizedY.clamp(-1.0, 1.0);

    // X axis rotation is controlled by Y pointer movement
    final rotateX = -clampedY * tilt;
    // Y axis rotation is controlled by X pointer movement
    final rotateY = clampedX * tilt;

    final transform = Matrix4.identity()
      ..setEntry(3, 2, 0.001) // perspective
      ..rotateX(rotateX)
      ..rotateY(rotateY);

    // Calculate shadow offset based on tilt
    final shadowOffsetX = clampedX * depth;
    final shadowOffsetY = clampedY * depth;

    return MouseRegion(
      onHover: (event) => _onPointerMove(event),
      onExit: (event) => _onPointerExit(event),
      child: GestureDetector(
        onPanUpdate: (details) =>
            _onPointerMove(PointerHoverEvent(position: details.localPosition)),
        onPanEnd: (details) => _onPointerExit(const PointerExitEvent()),
        child: TweenAnimationBuilder<Matrix4>(
          tween: Matrix4Tween(begin: transform, end: transform),
          duration: _reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 100),
          curve: Curves.easeOut,
          builder: (context, matrix, child) {
            return Transform(
              transform: matrix,
              alignment: FractionalOffset.center,
              child: Container(
                // The box itself asserts on negative dimensions ("NOT
                // NORMALIZED" constraints); the divisors above only protect
                // the tilt maths, not the layout.
                width: widget.width.isFinite && widget.width > 0
                    ? widget.width
                    : 0.0,
                height: widget.height.isFinite && widget.height > 0
                    ? widget.height
                    : 0.0,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(radius),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: depth,
                      spreadRadius: -5,
                      offset: Offset(-shadowOffsetX, -shadowOffsetY + 10),
                    ),
                  ],
                ),
                // Gloss/Reflection effect overlay
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(radius),
                      child: widget.child,
                    ),
                    // Only show gloss if hovering
                    if (_isHovering || _resetController.isAnimating)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(radius),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              // Same floor as the tilt maths above: a zero-size
                              // card must keep the highlight centred, not send
                              // NaN into the gradient's Alignment.
                              center: FractionalOffset(
                                (activePosition.dx /
                                        (widget.width <= 0
                                            ? 1.0
                                            : widget.width))
                                    .clamp(0.0, 1.0),
                                (activePosition.dy /
                                        (widget.height <= 0
                                            ? 1.0
                                            : widget.height))
                                    .clamp(0.0, 1.0),
                              ),
                              radius: 1.0,
                              colors: [
                                Colors.white.withValues(alpha: 0.15),
                                Colors.white.withValues(alpha: 0.0),
                              ],
                              stops: const [0.0, 0.8],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
