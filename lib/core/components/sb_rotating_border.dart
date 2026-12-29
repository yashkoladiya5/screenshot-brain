import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../design/tokens.dart';

/// A card whose border is a gradient that continuously rotates around the
/// edge, over a solid [backgroundColor] surface.
///
/// [gradientColors] should repeat its first color at the end for a seamless
/// loop (the default does). The rotation loops on [animationDuration] (a
/// negative value is bumped to 1 ms because the controller asserts) and
/// parks at a still frame under reduced motion; changing the duration later
/// updates the running controller's rate.
class SbRotatingBorder extends StatefulWidget {
  /// The card's content.
  final Widget child;

  /// The border's thickness; defaults to `3`.
  final double borderWidth;

  /// The card's corner radius; defaults to [SBRadius.md].
  final double borderRadius;

  /// The gradient's color stops, swept around the border; the first color
  /// should repeat last for a seamless loop.
  final List<Color> gradientColors;

  /// One full rotation's length; defaults to 4 s.
  final Duration animationDuration;

  /// The surface behind the gradient border; defaults to `Colors.black87`.
  final Color backgroundColor;

  const SbRotatingBorder({
    super.key,
    required this.child,
    this.borderWidth = 3.0,
    this.borderRadius = SBRadius.md,
    this.gradientColors = const [
      Colors.cyanAccent,
      Colors.pinkAccent,
      Colors.yellowAccent,
      Colors.cyanAccent, // Repeat first color for seamless loop
    ],
    this.animationDuration = const Duration(seconds: 4),
    this.backgroundColor = Colors.black87,
  });

  @override
  State<SbRotatingBorder> createState() => _SbRotatingBorderState();
}

class _SbRotatingBorderState extends State<SbRotatingBorder>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      // AnimationController asserts on a negative duration; clamp it.
      duration: widget.animationDuration.isNegative
          ? const Duration(milliseconds: 1)
          : widget.animationDuration,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _controller
        ..stop()
        ..value = 0.0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant SbRotatingBorder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animationDuration != oldWidget.animationDuration) {
      _controller.duration = widget.animationDuration.isNegative
          ? const Duration(milliseconds: 1)
          : widget.animationDuration;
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
    final radius = widget.borderRadius < 0 ? 0.0 : widget.borderRadius;
    // NaN survived the `< 0` check and reached EdgeInsets.all, which
    // asserts on non-finite padding.
    final borderWidth = widget.borderWidth.isFinite && widget.borderWidth > 0
        ? widget.borderWidth
        : 0.0;
    final colors = widget.gradientColors.length >= 2
        ? widget.gradientColors
        : [Colors.cyanAccent, Colors.pinkAccent];
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 1. The animating gradient layer (larger than box to allow rotation without clipping corners)
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Transform.scale(
                  scale: 1.5, // Ensure the spinning gradient covers the corners
                  child: Transform.rotate(
                    angle: _controller.value * 2 * math.pi,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: SweepGradient(colors: colors),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // 2. The inner background to hollow out the border
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.all(borderWidth),
              child: Container(
                decoration: BoxDecoration(
                  color: widget.backgroundColor,
                  borderRadius: BorderRadius.circular(
                    math.max(0, radius - (borderWidth / 2)),
                  ),
                ),
              ),
            ),
          ),

          // 3. The actual content
          Padding(padding: EdgeInsets.all(borderWidth), child: widget.child),
        ],
      ),
    );
  }
}
