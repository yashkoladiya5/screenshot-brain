import 'package:flutter/material.dart';
import 'dart:math' as math;

class SbShakingIcon extends StatefulWidget {
  final IconData icon;
  final double size;
  final Color? color;
  final Duration duration;
  final bool isShaking;

  const SbShakingIcon({
    super.key,
    required this.icon,
    this.size = 24.0,
    this.color,
    this.duration = const Duration(milliseconds: 500),
    this.isShaking = false,
  });

  @override
  State<SbShakingIcon> createState() => _SbShakingIconState();
}

class _SbShakingIconState extends State<SbShakingIcon> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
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
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      // Keep the icon still: the shake is purely decorative, and the widget
      // remains visible at its resting pose.
      _controller
        ..stop()
        ..value = 0.0;
    } else if (widget.isShaking && !_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(SbShakingIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isShaking != oldWidget.isShaking) {
      if (widget.isShaking && !_reduceMotion) {
        _controller.repeat();
      } else {
        _controller.stop();
        _controller.reset();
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
      animation: _controller,
      builder: (context, child) {
        // Create a shaking effect by rapidly oscillating rotation
        final sineValue = math.sin(_controller.value * math.pi * 6); // 3 full shakes per duration
        final rotation = sineValue * 0.2; // roughly 11 degrees max rotation
        
        return Transform.rotate(
          angle: rotation,
          child: child,
        );
      },
      child: Icon(
        widget.icon,
        // A negative icon size asserted inside Icon; clamp to the family
        // window.
        size: widget.size.isFinite && widget.size > 0
            ? widget.size.clamp(8.0, 200.0)
            : 24.0,
        color: widget.color ?? Theme.of(context).colorScheme.primary,
      ),
    );
  }
}
