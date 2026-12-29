import 'package:flutter/material.dart';

/// Wraps [child] with a loading shimmer: a translucent highlight band that
/// sweeps diagonally across the content on a loop, tinting whatever the
/// child paints (skeleton boxes, text placeholders, images).
///
/// The sweep runs on a repeating controller parked at the midpoint under
/// reduced motion, and a non-positive [duration] is bumped to 1 ms because
/// `repeat()` asserts on zero-length durations. Changing [duration] later
/// updates the running controller's rate.
class SbShimmer extends StatefulWidget {
  /// The content to shimmer over.
  final Widget child;

  /// One sweep cycle's length; defaults to 1500 ms.
  final Duration duration;

  const SbShimmer({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 1500),
  });

  @override
  State<SbShimmer> createState() => _SbShimmerState();
}

class _SbShimmerState extends State<SbShimmer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration <= Duration.zero
          ? const Duration(milliseconds: 1)
          : widget.duration,
    );
  }

  @override
  void didUpdateWidget(covariant SbShimmer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _controller.duration = widget.duration <= Duration.zero
          ? const Duration(milliseconds: 1)
          : widget.duration;
      if (!_reduceMotion && !_controller.isAnimating) _controller.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _controller
        ..stop()
        ..value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final baseColor = colorScheme.surfaceContainerHighest.withValues(
      alpha: 0.2,
    );
    final highlightColor = colorScheme.surfaceContainerHighest.withValues(
      alpha: 0.6,
    );

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              colors: [baseColor, highlightColor, baseColor],
              stops: const [0.1, 0.3, 0.4],
              begin: const Alignment(-1.0, -0.3),
              end: const Alignment(1.0, 0.3),
              transform: _SlidingGradientTransform(
                slidePercent: _controller.value,
              ),
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class _SlidingGradientTransform extends GradientTransform {
  final double slidePercent;

  const _SlidingGradientTransform({required this.slidePercent});

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(
      bounds.width * (slidePercent * 2 - 1),
      0.0,
      0.0,
    );
  }
}
