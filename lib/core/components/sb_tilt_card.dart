import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../design/tokens.dart';

/// A 3D tilt card: pointing at [child] (or panning on touch) tilts the card
/// in perspective toward the pointer by up to [maxTiltAngle] radians, with
/// the smoothed motion running through a 100 ms ease-out tween.
///
/// The [shadowColor] drop shadow shifts opposite the tilt while a diagonal
/// white glare gradient rotates and brightens with it; leaving the card
/// springs the tilt back to flat over 200 ms. Under reduced motion the card
/// never tilts and snaps flat on exit. [width]/[height] fall back to 300x400
/// when invalid, [borderRadius] clamps to zero, and a zero-size box is
/// guarded against NaN. The card is clipped to [borderRadius] and the
/// child's own semantics pass through.
class SbTiltCard extends StatefulWidget {
  /// The card content shown under the glare.
  final Widget child;

  /// Card width; defaults to 300.
  final double width;

  /// Card height; defaults to 400.
  final double height;

  /// Corner radius; defaults to [SBRadius.lg].
  final double borderRadius;

  /// Maximum tilt in radians at the card's edge; defaults to 0.2.
  final double maxTiltAngle;

  /// Base color of the drop shadow; defaults to black.
  final Color shadowColor;

  const SbTiltCard({
    super.key,
    required this.child,
    this.width = 300.0,
    this.height = 400.0,
    this.borderRadius = SBRadius.lg,
    this.maxTiltAngle = 0.2, // ~11 degrees
    this.shadowColor = Colors.black,
  });

  @override
  State<SbTiltCard> createState() => _SbTiltCardState();
}

class _SbTiltCardState extends State<SbTiltCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  Offset _tiltOffset = Offset.zero;
  bool _isHovered = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200), // Spring back duration
    );
    _controller.addListener(() {
      if (!_isHovered) {
        // Linearly interpolate back to 0,0 when not hovered
        setState(() {
          _tiltOffset =
              Offset.lerp(_tiltOffset, Offset.zero, _controller.value) ??
              Offset.zero;
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onHover(PointerEvent event) {
    if (!mounted || _reduceMotion) return;

    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final size = renderBox.size;
    final localPosition = renderBox.globalToLocal(event.position);

    // Normalize coordinates to -1.0 to 1.0 (center is 0,0). A box laid out
    // with zero width or height made that 0/0, and the NaN reached the tilt
    // matrix, which blanked the card out for the rest of the session.
    final double normalizedX =
        (localPosition.dx / (size.width <= 0 ? 1.0 : size.width)) * 2 - 1;
    final double normalizedY =
        (localPosition.dy / (size.height <= 0 ? 1.0 : size.height)) * 2 - 1;

    setState(() {
      _tiltOffset = Offset(normalizedX, normalizedY);
    });
  }

  void _onEnter(PointerEnterEvent event) {
    if (_reduceMotion) return;
    _controller.stop();
    setState(() {
      _isHovered = true;
    });
  }

  void _onExit(PointerExitEvent event) {
    setState(() {
      _isHovered = false;
      if (_reduceMotion) {
        _tiltOffset = Offset.zero;
      }
    });
    if (_reduceMotion) return;
    _controller.forward(from: 0.0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    // A negative/NaN radius asserted inside BorderRadius.circular.
    // A negative/NaN box size asserted inside the card Container.
    final double width = widget.width.isFinite && widget.width > 0
        ? widget.width
        : 300.0;
    final double height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 400.0;
    final radius = widget.borderRadius.isFinite && widget.borderRadius > 0
        ? widget.borderRadius
        : 0.0;
    return MouseRegion(
      onEnter: _onEnter,
      onHover: _onHover,
      onExit: _onExit,
      // We can also support touch devices by mapping pan gestures
      child: GestureDetector(
        onPanDown: (details) {
          _onEnter(const PointerEnterEvent());
          _onHover(PointerHoverEvent(position: details.globalPosition));
        },
        onPanUpdate: (details) {
          _onHover(PointerHoverEvent(position: details.globalPosition));
        },
        onPanEnd: (_) => _onExit(const PointerExitEvent()),
        onPanCancel: () => _onExit(const PointerExitEvent()),
        child: TweenAnimationBuilder<Offset>(
          // Smooth the immediate mouse jumps
          tween: Tween<Offset>(begin: Offset.zero, end: _tiltOffset),
          duration: const Duration(milliseconds: 100),
          curve: Curves.easeOut,
          builder: (context, smoothedOffset, child) {
            final double sTiltX = smoothedOffset.dx * widget.maxTiltAngle;
            final double sTiltY = -smoothedOffset.dy * widget.maxTiltAngle;
            final double sLight =
                ((smoothedOffset.dx + smoothedOffset.dy) / 2 + 1) / 2;

            final matrix = Matrix4.identity()
              ..setEntry(3, 2, 0.001) // perspective
              ..rotateX(sTiltY)
              ..rotateY(sTiltX);

            return Transform(
              transform: matrix,
              alignment: FractionalOffset.center,
              child: Container(
                width: width,
                height: height,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(radius),
                  boxShadow: [
                    // Dynamic shadow that shifts opposite to the tilt direction
                    BoxShadow(
                      color: widget.shadowColor.withValues(alpha: 0.3),
                      offset: Offset(
                        -smoothedOffset.dx * 20,
                        -smoothedOffset.dy * 20 + 20,
                      ),
                      blurRadius: 30,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(radius),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // The main content
                      widget.child,

                      // 3D Lighting glare effect
                      Positioned.fill(
                        child: IgnorePointer(
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Colors.white.withValues(alpha: 0.0),
                                  Colors.white.withValues(alpha: sLight * 0.4),
                                  Colors.white.withValues(alpha: 0.0),
                                ],
                                stops: const [0.0, 0.5, 1.0],
                                // Shift the gradient based on tilt to simulate moving light
                                transform: GradientRotation(
                                  math.pi / 4 +
                                      (smoothedOffset.dx * math.pi / 4),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
