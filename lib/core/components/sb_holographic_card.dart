import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A holographic trading-card effect: dragging tilts [child] in 3D up to 20
/// degrees, shifting a [foilColor1]/[foilColor2]/[foilColor3] iridescent
/// gradient (color-burn blend) and a diagonal white glare band across the
/// card while the drop shadow moves opposite the tilt.
///
/// Releasing springs the card back over 600 ms with an elastic curve; under
/// reduced motion the card never tilts and snaps flat on release. Geometry
/// sanitises non-finite or non-positive values to zero. The card is
/// announced to screen readers as "Holographic card" and its child content
/// is still read.
class SbHolographicCard extends StatefulWidget {
  /// The content shown on the card under the foil layers.
  final Widget child;

  /// Card width; defaults to 300.
  final double width;

  /// Card height; defaults to 420.
  final double height;

  /// Corner radius; defaults to 20.
  final double borderRadius;

  /// First foil color; defaults to magenta.
  final Color foilColor1;

  /// Second foil color; defaults to cyan.
  final Color foilColor2;

  /// Third foil color; defaults to yellow.
  final Color foilColor3;

  const SbHolographicCard({
    super.key,
    required this.child,
    this.width = 300.0,
    this.height = 420.0,
    this.borderRadius = 20.0,
    this.foilColor1 = const Color(0xFFFF00FF), // Magenta
    this.foilColor2 = const Color(0xFF00FFFF), // Cyan
    this.foilColor3 = const Color(0xFFFFFF00), // Yellow
  });

  @override
  State<SbHolographicCard> createState() => _SbHolographicCardState();
}

class _SbHolographicCardState extends State<SbHolographicCard>
    with SingleTickerProviderStateMixin {
  // We use touch positions to tilt the card and shift the holo gradient
  double _tiltX = 0;
  double _tiltY = 0;

  // Animation controller for when the user releases the card, returning it to center
  late AnimationController _restoreController;
  late CurvedAnimation _restoreAnimation;
  double _restoreStartX = 0;
  double _restoreStartY = 0;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _restoreController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _restoreAnimation = CurvedAnimation(
      parent: _restoreController,
      // SDK name for the "ease out elastic" bounce-back curve.
      curve: Curves.elasticOut,
    );

    _restoreController.addListener(() {
      setState(() {
        // Lerp from captured endpoints; multiplying the live tilt compounded
        // the elastic curve and made the card snap instead of settle.
        _tiltX = _restoreStartX * (1.0 - _restoreAnimation.value);
        _tiltY = _restoreStartY * (1.0 - _restoreAnimation.value);
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _restoreController.stop();
      _tiltX = 0;
      _tiltY = 0;
    }
  }

  @override
  void dispose() {
    _restoreAnimation.dispose();
    _restoreController.dispose();
    super.dispose();
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_restoreController.isAnimating) {
      _restoreController.stop();
    }

    setState(() {
      // Convert drag deltas into tilt degrees (max ~20 degrees)
      _tiltX -= details.delta.dy * 0.5;
      _tiltY += details.delta.dx * 0.5;

      _tiltX = _tiltX.clamp(-20.0, 20.0);
      _tiltY = _tiltY.clamp(-20.0, 20.0);
    });
  }

  void _onPanEnd(DragEndDetails details) {
    if (_reduceMotion) {
      setState(() {
        _tiltX = 0;
        _tiltY = 0;
      });
      return;
    }
    _restoreStartX = _tiltX;
    _restoreStartY = _tiltY;
    _restoreController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    // We convert the physical tilt into a shift in the gradient
    // When tilted left, gradient shifts right. When tilted up, gradient shifts down.
    final double gradientShiftX = -(_tiltY / 20.0);
    final double gradientShiftY = -(_tiltX / 20.0);

    final width = widget.width.isFinite && widget.width > 0
        ? widget.width
        : 0.0;
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    final radius = widget.borderRadius.isFinite && widget.borderRadius > 0
        ? widget.borderRadius
        : 0.0;
    return Semantics(
      container: true,
      label: 'Holographic card',
      child: GestureDetector(
        onPanUpdate: _onPanUpdate,
        onPanEnd: _onPanEnd,
        onPanCancel: () => _onPanEnd(DragEndDetails()),
        child: Transform(
          // Apply 3D perspective and physical rotation
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001) // perspective
            ..rotateX(_tiltX * math.pi / 180)
            ..rotateY(_tiltY * math.pi / 180),
          alignment: FractionalOffset.center,
          child: Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              color: Colors.white,
              boxShadow: [
                // Dynamic shadow that moves opposite to the tilt direction
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 20 + (_tiltX.abs() + _tiltY.abs()) * 0.5,
                  spreadRadius: 2,
                  offset: Offset(_tiltY, _tiltX * 1.5),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // 1. The base child content
                widget.child,

                // 2. The holographic foil layer
                // We use a sweep gradient combined with a linear gradient and BlendMode
                // to create an iridescent foil effect that reacts to the tilt!
                Positioned.fill(
                  child: BlendModeOverlay(
                    blendMode: BlendMode.colorBurn,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment(
                            gradientShiftX - 1.0,
                            gradientShiftY - 1.0,
                          ),
                          end: Alignment(
                            gradientShiftX + 1.0,
                            gradientShiftY + 1.0,
                          ),
                          colors: [
                            widget.foilColor1.withValues(alpha: 0.5),
                            widget.foilColor2.withValues(alpha: 0.5),
                            widget.foilColor3.withValues(alpha: 0.5),
                            widget.foilColor1.withValues(alpha: 0.5),
                          ],
                          stops: const [0.0, 0.3, 0.6, 1.0],
                        ),
                      ),
                    ),
                  ),
                ),

                // 3. Glare/Shine overlay
                // A sharp white diagonal line that sweeps across the card based on tilt
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment(
                          gradientShiftX - 1.5,
                          gradientShiftY - 1.5,
                        ),
                        end: Alignment(
                          gradientShiftX + 1.5,
                          gradientShiftY + 1.5,
                        ),
                        colors: [
                          Colors.white.withValues(alpha: 0.0),
                          Colors.white.withValues(alpha: 0.0),
                          Colors.white.withValues(alpha: 0.6),
                          Colors.white.withValues(alpha: 0.0),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                        stops: const [0.0, 0.4, 0.5, 0.6, 1.0],
                      ),
                    ),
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

//// Helper widget to apply advanced blend modes to children in Flutter: it
/// paints [child] through a white [ShaderMask] using [blendMode], so the
/// child's pixels are composited with the chosen blend mode against what's
/// underneath.
class BlendModeOverlay extends StatelessWidget {
  /// The widget whose pixels are composited.
  final Widget child;

  /// Blend mode applied over the child.
  final BlendMode blendMode;

  const BlendModeOverlay({
    super.key,
    required this.child,
    required this.blendMode,
  });

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: blendMode,
      shaderCallback: (bounds) {
        return const LinearGradient(
          colors: [Colors.white, Colors.white],
        ).createShader(bounds);
      },
      child: child,
    );
  }
}
