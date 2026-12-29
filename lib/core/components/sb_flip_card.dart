import 'package:flutter/material.dart';
import 'dart:math' as math;

/// Which axis [SbFlipCard] rotates around.
enum SbFlipDirection {
  /// Flip left-to-right (rotate around the vertical axis).
  horizontal,

  /// Flip top-to-bottom (rotate around the horizontal axis).
  vertical,
}

/// A two-sided card that flips between [front] and [back] with a 3D
/// rotation over [duration] (a negative value is bumped to 1 ms because the
/// controller asserts).
///
/// The starting face is [initialIsFront]; tapping the card (announced to
/// screen readers as a "Flip card" button) flips it, and hosts can also
/// flip programmatically through [SbFlipCardState.flip] via a GlobalKey.
/// The flip snaps instead of animating under reduced motion.
class SbFlipCard extends StatefulWidget {
  /// The face shown when the card is "front".
  final Widget front;

  /// The face shown when the card is "back".
  final Widget back;

  /// One flip's length; defaults to 600 ms.
  final Duration duration;

  /// The rotation axis; defaults to [SbFlipDirection.horizontal].
  final SbFlipDirection direction;

  /// Whether the card starts showing [front]; defaults to true.
  final bool initialIsFront;

  const SbFlipCard({
    super.key,
    required this.front,
    required this.back,
    this.duration = const Duration(milliseconds: 600),
    this.direction = SbFlipDirection.horizontal,
    this.initialIsFront = true,
  });

  @override
  State<SbFlipCard> createState() => _SbFlipCardState();
}

class _SbFlipCardState extends State<SbFlipCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  late bool _isFront;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _isFront = widget.initialIsFront;
    // AnimationController asserts on a negative duration; a caller computing
    // it from data would crash the first frame.
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration.isNegative
          ? const Duration(milliseconds: 1)
          : widget.duration,
    );

    _animation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic),
    );

    if (!_isFront) {
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Flips the card to the other face, animating over the configured
  /// [SbFlipCard.duration] (snapping under reduced motion).
  void flip() {
    setState(() {
      _isFront = !_isFront;
      if (_reduceMotion) {
        _controller.value = _isFront ? 0.0 : 1.0;
      } else if (_isFront) {
        _controller.reverse();
      } else {
        _controller.forward();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void didUpdateWidget(SbFlipCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _controller.duration = widget.duration.isNegative
          ? const Duration(milliseconds: 1)
          : widget.duration;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Flip card',
      onTap: flip,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: flip,
        child: AnimatedBuilder(
          animation: _animation,
          builder: (context, child) {
            final isUnder = _animation.value > 0.5;
            final angle = _animation.value * math.pi;

            final frontMatrix = Matrix4.identity()..setEntry(3, 2, 0.001);
            final backMatrix = Matrix4.identity()..setEntry(3, 2, 0.001);

            if (widget.direction == SbFlipDirection.horizontal) {
              frontMatrix.rotateY(angle);
              backMatrix.rotateY(angle + math.pi);
            } else {
              frontMatrix.rotateX(angle);
              backMatrix.rotateX(angle + math.pi);
            }

            return Stack(
              fit: StackFit.expand,
              children: [
                if (!isUnder)
                  Transform(
                    transform: frontMatrix,
                    alignment: Alignment.center,
                    child: widget.front,
                  ),
                if (isUnder)
                  Transform(
                    transform: backMatrix,
                    alignment: Alignment.center,
                    child: widget.back,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
