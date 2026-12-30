import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A 3D flip card that toggles between [front] and [back] when tapped,
/// rotating around the Y axis (or X axis when [isHorizontal] is false) over
/// [duration] with an ease-in-out-back curve.
///
/// The rotation is clamped so the overshooting curve never paints a face
/// upside-down, and the face swaps on the eased value to avoid a flicker at
/// the midpoint. A non-positive [duration] is bumped to 1 ms because the
/// controller asserts. Under reduced motion the card lands on the requested
/// side instantly. Exposed to screen readers as a "Flip card" button whose
/// checked state tracks which face is up.
class SbAnimated3DFlipCard extends StatefulWidget {
  /// The face shown while the front is up.
  final Widget front;

  /// The face shown while the back is up; re-rotated so it reads correctly.
  final Widget back;

  /// Card width; defaults to 300.
  final double width;

  /// Card height; defaults to 400.
  final double height;

  /// Length of one flip; defaults to 600 ms.
  final Duration duration;

  /// When true (default) the card flips left-to-right around the Y axis;
  /// when false it flips top-to-bottom around the X axis.
  final bool isHorizontal;

  const SbAnimated3DFlipCard({
    super.key,
    required this.front,
    required this.back,
    this.width = 300.0,
    this.height = 400.0,
    this.duration = const Duration(milliseconds: 600),
    this.isHorizontal = true,
  });

  @override
  State<SbAnimated3DFlipCard> createState() => _SbAnimated3DFlipCardState();
}

class _SbAnimated3DFlipCardState extends State<SbAnimated3DFlipCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _isFront = true;
  bool _reduceMotion = false;

  static Duration _safeDuration(Duration value) =>
      value <= Duration.zero ? const Duration(milliseconds: 1) : value;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _safeDuration(widget.duration),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void didUpdateWidget(SbAnimated3DFlipCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _controller.duration = _safeDuration(widget.duration);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggleCard() {
    if (_reduceMotion) {
      // Land instantly on the requested side instead of animating the flip.
      _controller
        ..stop()
        ..value = _isFront ? 1.0 : 0.0;
      _isFront = !_isFront;
      return;
    }
    if (_isFront) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
    _isFront = !_isFront;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      checked: !_isFront,
      label: 'Flip card',
      child: GestureDetector(
        onTap: _toggleCard,
        behavior: HitTestBehavior.opaque,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            // easeInOutBack overshoots past 1.0 mid-flip; unclamped the
            // rotation exceeded pi and briefly painted the back face
            // upside-down. Clamp so the eased rotation stays in range.
            final double curvedRotation =
                Curves.easeInOutBack.transform(_controller.value)
                    .clamp(0.0, 1.0) *
                math.pi;

            // Swap faces on the eased value: the raw linear value crossed
            // pi/2 at a different time than the eased rotation, producing a
            // one-frame flicker at the swap point.
            final bool isUnderThreshold = curvedRotation < (math.pi / 2);

            return SizedBox(
              // A negative/NaN box size asserted inside SizedBox; a
              // responsive caller can compute both from a shrinking viewport.
              width: widget.width.isFinite && widget.width > 0
                  ? widget.width
                  : 0.0,
              height: widget.height.isFinite && widget.height > 0
                  ? widget.height
                  : 0.0,
              child: Transform(
                alignment: FractionalOffset.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0015)
                  ..rotateX(widget.isHorizontal ? 0 : curvedRotation)
                  ..rotateY(widget.isHorizontal ? curvedRotation : 0),
                child: isUnderThreshold
                    ? widget.front
                    : Transform(
                        alignment: FractionalOffset.center,
                        transform: Matrix4.identity()
                          ..rotateX(widget.isHorizontal ? 0 : math.pi)
                          ..rotateY(widget.isHorizontal ? math.pi : 0),
                        child: widget.back,
                      ),
              ),
            );
          },
        ),
      ),
    );
  }
}
