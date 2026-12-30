import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../design/tokens.dart';

/// A container whose border is a [gradientColors] sweep gradient that
/// rotates around the box once per [duration], masking the centre with
/// [backgroundColor] so only the ring shows.
///
/// A negative [duration] is bumped to 1 ms because the controller asserts.
/// With [animated] false — or under reduced motion — the gradient freezes at
/// its first angle. Fewer than two gradient colors falls back to the
/// theme's primary and secondary. Non-finite [borderWidth] or [borderRadius]
/// values are clamped to zero.
class SbAnimatedBorder extends StatefulWidget {
  /// The content inside the border.
  final Widget child;

  /// Thickness of the visible border ring; defaults to 3.
  final double borderWidth;

  /// Corner radius of the outer and inner edges; defaults to [SBRadius.md].
  final double borderRadius;

  /// Colors of the rotating sweep gradient; the last color should repeat the
  /// first for a seamless loop.
  final List<Color> gradientColors;

  /// Time for one full rotation; defaults to 3 seconds.
  final Duration duration;

  /// Fill painted over the gradient centre; defaults to the theme's surface.
  final Color? backgroundColor;

  /// Stops the rotating gradient and shows the first colour as a plain
  /// border, for users with reduced motion or low-end devices.
  final bool animated;

  const SbAnimatedBorder({
    super.key,
    required this.child,
    this.borderWidth = 3.0,
    this.borderRadius = SBRadius.md,
    this.gradientColors = const [
      Colors.blue,
      Colors.purple,
      Colors.pink,
      Colors.blue, // Repeat first color for seamless loop
    ],
    this.duration = const Duration(seconds: 3),
    this.backgroundColor,
    this.animated = true,
  });

  @override
  State<SbAnimatedBorder> createState() => _SbAnimatedBorderState();
}

class _SbAnimatedBorderState extends State<SbAnimatedBorder>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    // AnimationController asserts on a negative duration; a caller computing
    // the speed from data would crash the first frame.
    _controller = AnimationController(
      vsync: this,
      duration: _safeDuration(widget.duration),
    )..repeat();
  }

  static Duration _safeDuration(Duration value) =>
      value.isNegative ? const Duration(milliseconds: 1) : value;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant SbAnimatedBorder oldWidget) {
    super.didUpdateWidget(oldWidget);
    // An AnimationController reads its duration only when a cycle starts, and
    // repeat() was called with the value captured in initState, so a caller
    // that changed the speed afterwards kept getting the original rotation
    // rate for as long as the widget lived.
    if (oldWidget.duration != widget.duration) {
      _controller.duration = _safeDuration(widget.duration);
      if (widget.animated && !_isReducedMotion(context)) {
        _controller.repeat();
      }
    }
    if (oldWidget.animated && !widget.animated) {
      _controller.stop();
    } else if (!oldWidget.animated &&
        widget.animated &&
        !_isReducedMotion(context)) {
      _controller.repeat();
    }
  }

  bool _isReducedMotion(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = widget.backgroundColor ?? theme.colorScheme.surface;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final colors = widget.gradientColors.length >= 2
        ? widget.gradientColors
        : [theme.colorScheme.primary, theme.colorScheme.secondary];
    final radius = widget.borderRadius.isFinite && widget.borderRadius > 0 ? widget.borderRadius : 0.0;
    final borderWidth = widget.borderWidth.isFinite && widget.borderWidth > 0 ? widget.borderWidth : 0.0;

    Widget frame(double angle) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: SweepGradient(
            colors: colors,
            transform: GradientRotation(angle),
          ),
        ),
        child: Padding(
          padding: EdgeInsets.all(borderWidth),
          child: Container(
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(
                math.max(0, radius - borderWidth),
              ),
            ),
            child: widget.child,
          ),
        ),
      );
    }

    if (!widget.animated || reduceMotion) {
      return frame(0);
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          // Outer container acts as the border
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: SweepGradient(
              colors: colors,
              // Rotate the gradient based on animation controller
              transform: GradientRotation(_controller.value * 2 * math.pi),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.all(borderWidth),
            child: Container(
              // Inner container masks the center so only the border is visible
              decoration: BoxDecoration(
                color: bg,
                // Adjust inner radius slightly to avoid clipping artifacts
                borderRadius: BorderRadius.circular(
                  math.max(0, radius - borderWidth),
                ),
              ),
              child: widget.child,
            ),
          ),
        );
      },
    );
  }
}
