import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A dark card with a radial [spotlightColor] glow that follows the
/// pointer: hovering (or dragging on touch) fades the spotlight in over
/// 200 ms and moves it with the cursor, and it fades out when the pointer
/// leaves.
///
/// Under reduced motion the spotlight never appears. [baseColor] fills the
/// card (default near-black), [spotlightRadius] sets the glow size (default
/// 150), and non-finite [width]/[height]/[spotlightRadius] values are
/// clamped to zero.
class SbAnimatedSpotlightCard extends StatefulWidget {
  /// The content centered on the card.
  final Widget child;

  /// Card width; defaults to 300.
  final double width;

  /// Card height; defaults to 200.
  final double height;

  /// Card fill color; defaults to near-black.
  final Color baseColor;

  /// Color of the spotlight glow; defaults to semi-transparent white.
  final Color spotlightColor;

  /// Radius of the spotlight glow; defaults to 150.
  final double spotlightRadius;

  const SbAnimatedSpotlightCard({
    super.key,
    required this.child,
    this.width = 300.0,
    this.height = 200.0,
    this.baseColor = const Color(0xFF1E1E1E),
    this.spotlightColor = const Color(0x44FFFFFF),
    this.spotlightRadius = 150.0,
  });

  @override
  State<SbAnimatedSpotlightCard> createState() =>
      _SbAnimatedSpotlightCardState();
}

class _SbAnimatedSpotlightCardState extends State<SbAnimatedSpotlightCard> {
  Offset _mousePosition = Offset.zero;
  bool _isHovering = false;
  bool _reduceMotion = false;

  void _onHover(PointerEvent details) {
    if (_reduceMotion) return;
    setState(() {
      _mousePosition = details.localPosition;
    });
  }

  void _onEnter(PointerEnterEvent details) {
    if (_reduceMotion) return;
    setState(() {
      _isHovering = true;
    });
  }

  void _onExit(PointerExitEvent details) {
    setState(() {
      _isHovering = false;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onHover: _onHover,
      onEnter: _onEnter,
      onExit: _onExit,
      child: GestureDetector(
        onPanUpdate: (details) {
          if (_reduceMotion) return;
          setState(() {
            _mousePosition = details.localPosition;
            _isHovering = true;
          });
        },
        onPanEnd: (_) {
          setState(() {
            _isHovering = false;
          });
        },
        child: Container(
          // The box itself asserts on negative/NaN dimensions (the painter
          // Size below is only one of the two consumers of these values).
          width: widget.width.isFinite && widget.width > 0
              ? widget.width
              : 0.0,
          height: widget.height.isFinite && widget.height > 0
              ? widget.height
              : 0.0,
          decoration: BoxDecoration(
            color: widget.baseColor,
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.1),
              width: 1.0,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              AnimatedOpacity(
                duration: _reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                opacity: _isHovering ? 1.0 : 0.0,
                child: CustomPaint(
                  // A negative canvas size handed the painter inverted
                  // coordinates; clamp the box the widget already renders.
                  size: Size(
                    widget.width.isFinite && widget.width > 0
                        ? widget.width
                        : 0.0,
                    widget.height.isFinite && widget.height > 0
                        ? widget.height
                        : 0.0,
                  ),
                  painter: _SpotlightPainter(
                    mousePosition: _mousePosition,
                    spotlightColor: widget.spotlightColor,
                    // A negative radius asserted inside the painter's
                    // RadialGradient.
                    radius: widget.spotlightRadius.isFinite &&
                            widget.spotlightRadius > 0
                        ? widget.spotlightRadius
                        : 0.0,
                  ),
                ),
              ),
              Center(child: widget.child),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  final Offset mousePosition;
  final Color spotlightColor;
  final double radius;

  _SpotlightPainter({
    required this.mousePosition,
    required this.spotlightColor,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Rect.fromCircle(center: mousePosition, radius: radius);

    final Paint paint = Paint()
      ..shader = RadialGradient(
        colors: [spotlightColor, spotlightColor.withValues(alpha: 0.0)],
        stops: const [0.0, 1.0],
      ).createShader(rect);

    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);
  }

  @override
  bool shouldRepaint(covariant _SpotlightPainter oldDelegate) {
    return oldDelegate.mousePosition != mousePosition ||
        oldDelegate.spotlightColor != spotlightColor ||
        oldDelegate.radius != radius;
  }
}
