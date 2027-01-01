import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A shake wrapper: flipping [shake] to true runs a damped left/right
/// shake — a sine wave of [shakeCount] full swings at [shakeOffset] pixels,
/// decaying to zero over [duration] — and a second flip re-triggers it.
///
/// A negative [duration] is clamped to 1 ms, [shakeCount] is clamped to
/// 0-100 and [shakeOffset] to 0-200 (non-finite values fall back to 3 and
/// 10 so the transform never receives NaN). Under reduced motion the child
/// settles at its resting offset immediately. The child is not touched while
/// shrinking, so the animation isolates repaints to the wrapper.
class SbShakeAnimation extends StatefulWidget {
  /// The content that shakes.
  final Widget child;

  /// Whether the shake should run; true after false re-triggers it.
  final bool shake;

  /// Number of full left-right swings; defaults to 3.
  final double shakeCount;

  /// Peak horizontal displacement in pixels; defaults to 10.
  final double shakeOffset;

  /// Length of the whole shake; defaults to 400 ms.
  final Duration duration;

  const SbShakeAnimation({
    super.key,
    required this.child,
    required this.shake,
    this.shakeCount = 3,
    this.shakeOffset = 10,
    this.duration = const Duration(milliseconds: 400),
  });

  @override
  State<SbShakeAnimation> createState() => _SbShakeAnimationState();
}

class _SbShakeAnimationState extends State<SbShakeAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    // AnimationController asserts on a negative duration; a caller computing
    // it from data would crash the first frame.
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration.isNegative
          ? const Duration(milliseconds: 1)
          : widget.duration,
    );

    // We use a sine wave to create the left/right shaking motion
    _animation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.linear));

    if (widget.shake) {
      _controller.forward();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      // Settle at the end frame so the child sits at its resting offset.
      _controller
        ..stop()
        ..value = 1.0;
    }
  }

  @override
  void didUpdateWidget(SbShakeAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _controller.duration = widget.duration.isNegative
          ? const Duration(milliseconds: 1)
          : widget.duration;
    }
    if (widget.shake && !oldWidget.shake) {
      if (_reduceMotion) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        // Value goes from 0.0 to 1.0
        // We want it to swing left/right shakeCount times
        // sin(progress * pi * 2 * count) gives us smooth oscillation between -1 and 1

        // Dampen the effect as it gets closer to the end
        final double dampening = 1.0 - _animation.value;

        // A NaN count/offset travelled straight into Transform.translate's
        // offset, which asserts on non-finite values; clamp both.
        final double shakeCount = widget.shakeCount.isFinite
            ? widget.shakeCount.clamp(0.0, 100.0)
            : 3.0;
        final double shakeOffset = widget.shakeOffset.isFinite
            ? widget.shakeOffset.abs().clamp(0.0, 200.0)
            : 10.0;

        final double sineValue = math.sin(
          _animation.value * math.pi * 2 * shakeCount,
        );

        final double currentOffset = sineValue * shakeOffset * dampening;

        return Transform.translate(
          offset: Offset(currentOffset, 0),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
