import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A shimmering skeleton shape: a rounded [baseColor] block swept by a
/// [highlightColor] band through a ShaderMask, moving left to right every
/// [duration] (a non-positive value is clamped to 1 ms so the controller
/// can tick).
///
/// The [SbShimmerSkeleton.circular] factory builds a round avatar
/// placeholder of the given size. Under reduced motion the shimmer freezes
/// mid-sweep. Non-finite widths expand while non-positive values collapse to
/// zero; [height] and [borderRadius] clamp to zero when non-finite or
/// non-positive. The skeleton is excluded from semantics and announced as a
/// live region "Loading" unless [semanticLabel] is blank.
class SbShimmerSkeleton extends StatefulWidget {
  /// Width of the skeleton; defaults to the incoming width constraint.
  final double width;

  /// Height of the skeleton; defaults to 20.
  final double height;

  /// Corner radius; defaults to [SBRadius.sm], or half the size for
  /// [SbShimmerSkeleton.circular].
  final double borderRadius;

  /// Base fill color; defaults to light grey.
  final Color baseColor;

  /// Color of the sweeping highlight; defaults to near-white.
  final Color highlightColor;

  /// Length of one full sweep; defaults to 1500 ms and is floored at 1 ms.
  final Duration duration;

  /// Accessibility announcement; set to an empty string for a decorative
  /// skeleton next to a parent loading announcement.
  final String semanticLabel;

  const SbShimmerSkeleton({
    super.key,
    this.width = double.infinity,
    this.height = 20.0,
    this.borderRadius = SBRadius.sm,
    this.baseColor = const Color(0xFFE0E0E0),
    this.highlightColor = const Color(0xFFF5F5F5),
    this.duration = const Duration(milliseconds: 1500),
    this.semanticLabel = 'Loading',
  });

  /// Factory constructor for a common circular avatar skeleton
  factory SbShimmerSkeleton.circular({
    double size = 48.0,
    Color baseColor = const Color(0xFFE0E0E0),
    Color highlightColor = const Color(0xFFF5F5F5),
  }) {
    return SbShimmerSkeleton(
      width: size,
      height: size,
      borderRadius: size / 2,
      baseColor: baseColor,
      highlightColor: highlightColor,
    );
  }

  @override
  State<SbShimmerSkeleton> createState() => _SbShimmerSkeletonState();
}

class _SbShimmerSkeletonState extends State<SbShimmerSkeleton>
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
  void didUpdateWidget(covariant SbShimmerSkeleton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _controller.duration = widget.duration <= Duration.zero
          ? const Duration(milliseconds: 1)
          : widget.duration;
      if (!_reduceMotion && !_controller.isAnimating) _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.width.isFinite
        ? (widget.width < 0 ? 0.0 : widget.width)
        : double.infinity;
    final height = widget.height.isFinite && widget.height > 0
        ? widget.height
        : 0.0;
    final radius = widget.borderRadius.isFinite && widget.borderRadius > 0
        ? widget.borderRadius
        : 0.0;
    final label = widget.semanticLabel.trim();
    final skeleton = ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          // We use ShaderMask to apply the animating gradient exactly over the geometry of the child
          return ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) {
              final double percent = _controller.value;
              // Map animation value 0.0 -> 1.0 to gradient stops moving from left to right
              // We expand the range so it smoothly enters and exits the bounds
              final double start = (percent * 2) - 1.0;

              return LinearGradient(
                colors: [
                  widget.baseColor,
                  widget.highlightColor,
                  widget.baseColor,
                ],
                stops: [
                  (start - 0.3).clamp(0.0, 1.0),
                  start.clamp(0.0, 1.0),
                  (start + 0.3).clamp(0.0, 1.0),
                ],
                begin: const Alignment(-1.0, -0.3),
                end: const Alignment(
                  1.0,
                  0.3,
                ), // Slight diagonal sweep looks more natural
              ).createShader(bounds);
            },
            child: Container(
              width: width,
              height: height,
              decoration: BoxDecoration(
                color: Colors
                    .white, // The color here doesn't matter due to srcATop blend mode, but it must be opaque to provide the alpha mask
                borderRadius: BorderRadius.circular(radius),
              ),
            ),
          );
        },
      ),
    );
    if (label.isEmpty) return skeleton;
    return Semantics(label: label, liveRegion: true, child: skeleton);
  }
}
