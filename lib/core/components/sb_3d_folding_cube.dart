import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A 3D cube that folds itself up from a flat cross-shaped net: it
/// auto-folds 500 ms after first build over a 2-second animation, then can
/// be double-tapped to fold/unfold and dragged to spin it in perspective.
///
/// Face 0 anchors the cube as its bottom; faces 1-4 fold up from its edges
/// and face 5 chains off the front face at double the fold angle. Each face
/// gets a hardcoded shading overlay to suggest lighting. Under reduced
/// motion the cube starts folded (dragging still spins it, since that
/// gesture is user-driven) and double-tap snaps instead of animating. A
/// non-finite or non-positive [size] collapses the cube to zero.
class Sb3dFoldingCube extends StatefulWidget {
  /// The cube's edge length in logical pixels; defaults to `200`.
  final double size;

  /// Exactly six face widgets, ordered bottom, front, back, left, right,
  /// top.
  final List<Widget> faces;
  
  const Sb3dFoldingCube({
    super.key,
    this.size = 200.0,
    required this.faces,
  }) : assert(faces.length == 6, 'A cube must have exactly 6 faces');

  @override
  State<Sb3dFoldingCube> createState() => _Sb3dFoldingCubeState();
}

class _Sb3dFoldingCubeState extends State<Sb3dFoldingCube> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;
  Timer? _autoFoldTimer;

  // Interactive rotation variables
  double _rx = math.pi / 4; // Initial tilt
  double _ry = math.pi / 4; // Initial spin

  @override
  void initState() {
    super.initState();
    // Controls the "folding" animation (0.0 = flat net, 1.0 = folded cube)
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    // Auto-fold on start. A cancellable timer (rather than Future.delayed)
    // means a widget disposed within the delay leaves nothing pending.
    _autoFoldTimer = Timer(const Duration(milliseconds: 500), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final wasReduced = _reduceMotion;
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion && !wasReduced) {
      // Reduced motion shows the folded cube immediately; dragging still
      // spins it because that gesture is user-driven, not autoplay.
      // Gated on the transition: re-applying on every dependency change
      // (text-scale, platform tweaks) snapped a cube the user had manually
      // unfolded back to the folded state.
      _controller
        ..stop()
        ..value = 1.0;
    }
  }

  @override
  void dispose() {
    _autoFoldTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onPanUpdate(DragUpdateDetails details) {
    setState(() {
      _ry -= details.delta.dx * 0.01;
      _rx += details.delta.dy * 0.01;
    });
  }

  void _toggleFold() {
    if (_reduceMotion) {
      _controller.value = _controller.value >= 1.0 ? 0.0 : 1.0;
      return;
    }
    if (_controller.isCompleted) {
      _controller.reverse();
    } else {
      _controller.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    // A negative/NaN size produced a NaN layout box.
    final size = widget.size.isFinite && widget.size > 0 ? widget.size : 0.0;
    return Semantics(
      label: 'Folding cube, double tap to fold or unfold',
      child: GestureDetector(
      onPanUpdate: _onPanUpdate,
      onDoubleTap: _toggleFold,
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final double foldProgress = Curves.easeInOutCubic.transform(_controller.value);
            
            // At foldProgress 0.0, it's a flat cross (the net of a cube)
            // At foldProgress 1.0, it's a fully folded 3D cube
            final double foldAngle = foldProgress * (math.pi / 2); // Folds up to 90 degrees
            
            // Base Transform for the entire object (for interactive spinning)
            final Matrix4 baseTransform = Matrix4.identity()
              ..setEntry(3, 2, 0.002) // Perspective distortion
              ..rotateX(_rx)
              ..rotateY(_ry);

            return Transform(
              transform: baseTransform,
              alignment: FractionalOffset.center,
              child: SizedBox(
                width: size,
                height: size,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    // To build the cube, we treat Face 0 as the bottom base of the cross
                    // All other faces are chained off of it or its neighbors.
                    // Instead of a true hierarchy (which requires complex recursive Transforms),
                    // we can mathematically calculate the absolute transform for each face from the center.

                    // FACE 0: BOTTOM (The static anchor)
                    _buildFace(
                      index: 0,
                      transform: Matrix4.identity()
                        ..translateByDouble(0.0, 0.0, size / 2 * foldProgress, 1.0), 
                        // It pushes out along Z as it folds to keep the cube centered
                    ),
                    
                    // FACE 1: FRONT (Folds up from Bottom's top edge)
                    _buildFace(
                      index: 1,
                      transform: Matrix4.identity()
                        ..translateByDouble(0.0, -size / 2, size / 2 * foldProgress, 1.0) // Move to top edge
                        ..rotateX(foldAngle) // Fold it
                        ..translateByDouble(0.0, size / 2, 0.0, 1.0), // Move pivot back
                    ),
                    
                    // FACE 2: BACK (Folds up from Bottom's bottom edge)
                    _buildFace(
                      index: 2,
                      transform: Matrix4.identity()
                        ..translateByDouble(0.0, size / 2, size / 2 * foldProgress, 1.0)
                        ..rotateX(-foldAngle)
                        ..translateByDouble(0.0, -size / 2, 0.0, 1.0),
                    ),
                    
                    // FACE 3: LEFT (Folds up from Bottom's left edge)
                    _buildFace(
                      index: 3,
                      transform: Matrix4.identity()
                        ..translateByDouble(-size / 2, 0.0, size / 2 * foldProgress, 1.0)
                        ..rotateY(-foldAngle)
                        ..translateByDouble(size / 2, 0.0, 0.0, 1.0),
                    ),
                    
                    // FACE 4: RIGHT (Folds up from Bottom's right edge)
                    _buildFace(
                      index: 4,
                      transform: Matrix4.identity()
                        ..translateByDouble(size / 2, 0.0, size / 2 * foldProgress, 1.0)
                        ..rotateY(foldAngle)
                        ..translateByDouble(-size / 2, 0.0, 0.0, 1.0),
                    ),
                    
                    // FACE 5: TOP (Chained off the FRONT face)
                    // It folds off the front face, so its angle is 2x the fold angle
                    _buildFace(
                      index: 5,
                      transform: Matrix4.identity()
                        ..translateByDouble(0.0, -size / 2, size / 2 * foldProgress, 1.0) // Anchor to Front's top
                        ..rotateX(foldAngle) // First fold (Front)
                        ..translateByDouble(0.0, -size, 0.0, 1.0) // Move to top edge of Front
                        ..rotateX(foldAngle) // Second fold (Top)
                        ..translateByDouble(0.0, size / 2, 0.0, 1.0), // Move pivot
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
      ),
    );
  }

  Widget _buildFace({required int index, required Matrix4 transform}) {
    // To make it look like a physical box with shading, we calculate a dynamic lighting shadow
    // based on the face's absolute normal vector relative to a static light source.
    // For simplicity, we just use a hardcoded color shading trick.
    final size = widget.size.isFinite && widget.size > 0 ? widget.size : 0.0;
    final List<Color> shadingColors = [
      Colors.black.withValues(alpha: 0.1), // Bottom
      Colors.black.withValues(alpha: 0.0), // Front
      Colors.black.withValues(alpha: 0.4), // Back
      Colors.black.withValues(alpha: 0.3), // Left
      Colors.black.withValues(alpha: 0.2), // Right
      Colors.black.withValues(alpha: 0.0), // Top
    ];

    return Transform(
      transform: transform,
      alignment: Alignment.center,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.black.withValues(alpha: 0.5), width: 1.0),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            widget.faces[index],

            // Shading overlay
            Container(color: shadingColors[index]),
          ],
        ),
      ),
    );
  }
}
