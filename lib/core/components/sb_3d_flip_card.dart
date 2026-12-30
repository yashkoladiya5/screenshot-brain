import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../design/tokens.dart';

/// A two-sided card that flips between [front] and [back] with a 3D
/// rotation over [duration] (a negative duration is clamped to zero
/// because the controller asserts).
///
/// Tapping the card — announced to screen readers as a "Flip card" button —
/// flips it; past the halfway point the back face is shown un-mirrored.
/// Under reduced motion the flip happens instantly.
class Sb3DFlipCard extends StatefulWidget {
  /// The face shown while the front is up.
  final Widget front;

  /// The face shown while the back is up; re-flipped horizontally so it
  /// reads correctly.
  final Widget back;

  /// Card width; defaults to 300.
  final double width;

  /// Card height; defaults to 200.
  final double height;

  /// Length of one flip; defaults to 600 ms.
  final Duration duration;

  const Sb3DFlipCard({
    super.key,
    required this.front,
    required this.back,
    this.width = 300.0,
    this.height = 200.0,
    this.duration = const Duration(milliseconds: 600),
  });

  @override
  State<Sb3DFlipCard> createState() => _Sb3DFlipCardState();
}

class _Sb3DFlipCardState extends State<Sb3DFlipCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  bool _isFront = true;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    // AnimationController asserts on a negative duration; a caller computing
    // it from a data-driven value would crash the first frame.
    _controller = AnimationController(vsync: this, duration: _safeDuration(widget.duration));

    _animation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutBack),
    );
  }

  static Duration _safeDuration(Duration duration) {
    // Duration cannot be non-finite, only negative — and the controller
    // asserts on anything below zero.
    return duration.isNegative ? Duration.zero : duration;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void didUpdateWidget(Sb3DFlipCard oldWidget) {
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

  void _flip() {
    setState(() {
      _isFront = !_isFront;
    });
    if (_reduceMotion) {
      _controller.value = _isFront ? 0.0 : 1.0;
    } else if (_isFront) {
      _controller.reverse();
    } else {
      _controller.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Flip card',
      onTap: _flip,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: _flip,
        child: SizedBox(
          // Negative dimensions asserted inside the card box (the
          // duration is sanitized, the box was not).
          width: widget.width.isFinite && widget.width > 0
              ? widget.width
              : 0.0,
          height: widget.height.isFinite && widget.height > 0
              ? widget.height
              : 0.0,
          child: AnimatedBuilder(
            animation: _animation,
            builder: (context, child) {
              final double value = _animation.value;
              // Angle in radians (0 to Pi)
              final double angle = value * math.pi;

              // Are we past the halfway point (90 degrees)?
              final bool showBack = angle > (math.pi / 2);

              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.001) // perspective
                  ..rotateY(angle),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(SBRadius.md),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 15,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(SBRadius.md),
                    child: showBack
                        ? Transform(
                            // When showing the back, we need to flip it horizontally again
                            // so the content isn't mirrored!
                            alignment: Alignment.center,
                            transform: Matrix4.rotationY(math.pi),
                            child: widget.back,
                          )
                        : widget.front,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
