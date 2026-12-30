import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A horizontal cube-face slider: [children] rotate up to 90 degrees around
/// a vertical edge as they move away from center, each darkened by an
/// overlay that grows as the face turns away.
///
/// Requires at least two children. The active face is announced to screen
/// readers as "Cube slider. Item N of M"; under reduced motion the current
/// page is shown flat and fully opaque instead of mid-rotation.
class Sb3DCubeSlider extends StatefulWidget {
  /// The faces of the slider; must contain more than one child.
  final List<Widget> children;

  /// Height of the slider, which also sets the cube edge length; defaults to
  /// 200.
  final double height;

  /// Backdrop color behind the faces; defaults to black.
  final Color backgroundColor;

  const Sb3DCubeSlider({
    super.key,
    required this.children,
    this.height = 200.0,
    this.backgroundColor = Colors.black,
  }) : assert(children.length > 1);

  @override
  State<Sb3DCubeSlider> createState() => _Sb3DCubeSliderState();
}

class _Sb3DCubeSliderState extends State<Sb3DCubeSlider> {
  PageController? _pageController;
  double _currentPageValue = 0.0;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController()
      ..addListener(() {
        if (!mounted) return;
        setState(() {
          _currentPageValue = _pageController!.page ?? 0.0;
        });
      });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    return Semantics(
      container: true,
      // Accessibility parity with the sibling carousels: a screen reader
      // announces the active face instead of an unlabeled page view.
      label:
          'Cube slider. Item ${(_currentPageValue.round() + 1).clamp(1, widget.children.length)} '
          'of ${widget.children.length}',
      child: Container(
        height: height,
        color: widget.backgroundColor,
        child: PageView.builder(
        controller: _pageController,
        itemCount: widget.children.length,
        itemBuilder: (context, index) {
          // Calculate how far this page is from the center
          // 0 = center, -1 = left, 1 = right
          final double value = index - _currentPageValue;

          // If a page is completely out of view, don't waste math on it
          if (value <= -1.0 || value >= 1.0) {
            return const SizedBox.shrink();
          }

          // We want the cube faces to rotate up to 90 degrees (pi/2 radians)
          final double rotationY = value * (math.pi / 2);

          // When rotating away, we push it back in Z space to complete the cube illusion
          final double z = (value.abs() * height / 2);

          // And we adjust X position so the edges stay perfectly aligned
          final double x = value * (height / 2);

          // Darken the page as it turns away from the user
          final double opacity = (1 - value.abs().clamp(0.0, 1.0));

          // Reduced motion shows a flat, fully-opaque current page instead
          // of a mid-rotation cube face.
          if (_reduceMotion) {
            return Opacity(
              opacity: value.abs() < 0.5 ? 1.0 : 0.0,
              child: widget.children[index],
            );
          }

          return Transform(
            alignment: value < 0 ? Alignment.centerRight : Alignment.centerLeft,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001) // perspective
              ..translateByDouble(x, 0.0, -z, 1.0) // Move back and shift
              ..rotateY(rotationY), // Rotate
            child: Stack(
              fit: StackFit.expand,
              children: [
                widget.children[index],
                // Add a dynamic shadow overlay that gets darker as it rotates away
                Positioned.fill(
                  child: IgnorePointer(
                    child: Container(
                      color: Colors.black.withValues(
                        alpha: (1.0 - opacity) * 0.8,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
        ),
      ),
    );
  }
}
