import 'package:flutter/material.dart';
import 'dart:ui' as ui;

/// A magnifying-glass lens over [child]: dragging inside the widget shows a
/// circular lens of [radius] that magnifies the content beneath it by
/// [magnificationScale] through a backdrop image filter, ringed by
/// [borderColor] and cast with a soft shadow.
///
/// The lens follows the touch, hides outside the widget bounds, and
/// disappears on release or cancel. Non-finite or non-positive [radius] or
/// [borderWidth] render as zero. The lens is purely visual and ignores
/// pointers, leaving the child's own gestures untouched.
class SbMagnifyingGlass extends StatefulWidget {
  /// The content being magnified.
  final Widget child;

  /// Radius of the circular lens; defaults to 60.
  final double radius;

  /// Magnification factor applied inside the lens; defaults to 2.0.
  final double magnificationScale;

  /// Color of the lens rim; defaults to white.
  final Color borderColor;

  /// Thickness of the lens rim; defaults to 3.
  final double borderWidth;

  const SbMagnifyingGlass({
    super.key,
    required this.child,
    this.radius = 60.0,
    this.magnificationScale = 2.0,
    this.borderColor = Colors.white,
    this.borderWidth = 3.0,
  });

  @override
  State<SbMagnifyingGlass> createState() => _SbMagnifyingGlassState();
}

class _SbMagnifyingGlassState extends State<SbMagnifyingGlass> {
  Offset? _magnifierPosition;
  bool _isMagnifying = false;

  void _updatePosition(Offset globalPosition) {
    // We need to convert global position to local position within this widget
    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final localPosition = renderBox.globalToLocal(globalPosition);

    // Constrain to bounds
    final size = renderBox.size;
    if (localPosition.dx < 0 ||
        localPosition.dx > size.width ||
        localPosition.dy < 0 ||
        localPosition.dy > size.height) {
      setState(() {
        _isMagnifying = false;
      });
      return;
    }

    setState(() {
      _isMagnifying = true;
      _magnifierPosition = localPosition;
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanDown: (details) => _updatePosition(details.globalPosition),
      onPanUpdate: (details) => _updatePosition(details.globalPosition),
      onPanEnd: (_) => setState(() => _isMagnifying = false),
      onPanCancel: () => setState(() => _isMagnifying = false),
      child: Stack(
        children: [
          // 1. Base content
          widget.child,

          // 2. Magnifying Glass
          if (_isMagnifying && _magnifierPosition != null)
            Positioned(
              left: _magnifierPosition!.dx - widget.radius,
              top: _magnifierPosition!.dy - widget.radius,
              child: IgnorePointer(
                child: Container(
                  // A negative radius/borderWidth asserted inside the
                  // circle container and Border.all.
                  width: widget.radius.isFinite && widget.radius > 0
                      ? widget.radius * 2
                      : 0.0,
                  height: widget.radius.isFinite && widget.radius > 0
                      ? widget.radius * 2
                      : 0.0,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: widget.borderColor,
                      width: widget.borderWidth.isFinite &&
                              widget.borderWidth > 0
                          ? widget.borderWidth
                          : 0.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 10,
                        spreadRadius: 2,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: BackdropFilter(
                      // The ImageFilter.matrix applies the magnification transformation
                      filter: ui.ImageFilter.matrix(
                        (Matrix4.identity()
                              // Move origin to center of magnifier to scale from center
                              ..translateByDouble(
                                _magnifierPosition!.dx,
                                _magnifierPosition!.dy,
                                0.0,
                                1.0,
                              )
                              ..scaleByDouble(widget.magnificationScale,
                                  widget.magnificationScale,
                                  widget.magnificationScale,
                                  1.0)
                              ..translateByDouble(
                                -_magnifierPosition!.dx,
                                -_magnifierPosition!.dy,
                                0.0,
                                1.0,
                              ))
                            .storage,
                      ),
                      child: Container(
                        color: Colors
                            .transparent, // Required to make BackdropFilter work
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
