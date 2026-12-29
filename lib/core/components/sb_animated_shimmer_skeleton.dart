import 'package:flutter/material.dart';

/// A rectangular (or [circle]) placeholder block with a diagonal shimmer
/// gradient sweeping across it, used to skeleton-load content before its
/// real size and shape are known.
///
/// Under reduced motion the sweep parks at the midpoint instead of looping,
/// and a non-positive [duration] is bumped to 1 ms because `repeat()`
/// asserts on zero-length durations. Non-finite or non-positive [width] and
/// [height] collapse the block to zero.
class SbAnimatedShimmerSkeleton extends StatefulWidget {
  /// The block's width; non-finite or non-positive values collapse it to
  /// zero width.
  final double width;

  /// The block's height; also drives the corner radius when [circle] is
  /// false and the diameter when it is true.
  final double height;

  /// The block's corner radius; defaults to 8. Ignored when [circle] is
  /// true.
  final BorderRadius? borderRadius;

  /// The gradient's base color; defaults to light grey.
  final Color baseColor;

  /// The moving highlight's color; defaults to near-white.
  final Color highlightColor;

  /// One sweep cycle's length; defaults to 1500 ms.
  final Duration duration;

  /// Renders a circle (avatar placeholder) instead of a rounded rectangle.
  final bool circle;

  /// Accessibility label; defaults to `Loading`. The shimmer paints no text,
  /// so without this a screen reader announces nothing for the placeholder.
  final String semanticLabel;

  const SbAnimatedShimmerSkeleton({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius,
    this.baseColor = const Color(0xFFE0E0E0),
    this.highlightColor = const Color(0xFFF5F5F5),
    this.duration = const Duration(milliseconds: 1500),
    this.circle = false,
    this.semanticLabel = 'Loading',
  });

  @override
  State<SbAnimatedShimmerSkeleton> createState() =>
      _SbAnimatedShimmerSkeletonState();
}

class _SbAnimatedShimmerSkeletonState extends State<SbAnimatedShimmerSkeleton>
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
  void didUpdateWidget(covariant SbAnimatedShimmerSkeleton oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The repeating controller holds the duration it was built with, so
    // changing the shimmer speed later had no effect at all - the skeleton
    // kept pulsing at the original rate.
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration <= Duration.zero
          ? const Duration(milliseconds: 1)
          : widget.duration;
      if (!_reduceMotion) _controller.repeat();
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.width.isFinite && widget.width > 0
        ? widget.width
        : 0.0;
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    final radius = widget.circle
        ? BorderRadius.circular(height / 2)
        : (widget.borderRadius ?? BorderRadius.circular(8.0));
    final label = widget.semanticLabel.trim();
    return Semantics(
      label: label.isEmpty ? null : label,
      liveRegion: true,
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final double gradientPosition = -1.0 + (_controller.value * 3.0);

            return Container(
              width: width,
              height: height,
              decoration: BoxDecoration(
                shape: widget.circle ? BoxShape.circle : BoxShape.rectangle,
                borderRadius: widget.circle ? null : radius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  stops: const [0.1, 0.5, 0.9],
                  colors: [
                    widget.baseColor,
                    widget.highlightColor,
                    widget.baseColor,
                  ],
                  transform: _SlidingGradientTransform(
                    slidePercent: gradientPosition,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SlidingGradientTransform extends GradientTransform {
  final double slidePercent;

  const _SlidingGradientTransform({required this.slidePercent});

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(bounds.width * slidePercent, 0.0, 0.0);
  }
}
