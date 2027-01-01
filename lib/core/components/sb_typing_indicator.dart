import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A three-dot typing indicator: dots of [size] bob upward on a sine wave
/// up to half their size with their opacity rising from 30% to full as they
/// lift, phase-shifted by 0.2 of the [duration] per dot and looping every
/// [duration] (a negative value is clamped to 1 ms).
///
/// Dot size is sanitized — non-finite or non-positive values fall back to 8
/// and valid sizes clamp to 2-100 — with spacing of 80% of the dot size.
/// Under reduced motion the animation stops mid-bounce. [color] defaults to
/// the theme's primary. Announced to screen readers with [semanticLabel]
/// (default "Typing").
class SbTypingIndicator extends StatefulWidget {
  /// Diameter of each dot and scale of the bounce; defaults to 8 and clamps
  /// to 2-100.
  final double size;

  /// Color of the dots; defaults to the theme's primary.
  final Color? color;

  /// Length of one full wave cycle; defaults to 1200 ms and is floored at
  /// 1 ms.
  final Duration duration;

  /// Accessibility label; defaults to `Typing`.
  final String? semanticLabel;

  const SbTypingIndicator({
    super.key,
    this.size = 8.0,
    this.color,
    this.duration = const Duration(milliseconds: 1200),
    this.semanticLabel,
  });

  @override
  State<SbTypingIndicator> createState() => _SbTypingIndicatorState();
}

class _SbTypingIndicatorState extends State<SbTypingIndicator>
    with SingleTickerProviderStateMixin {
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

  /// Dot edge, sanitized: a zero/negative size asserted inside the dot
  /// Containers and made the opacity division below divide by zero.
  static double _safeSize(double size) =>
      size.isFinite && size > 0 ? size.clamp(2.0, 100.0) : 8.0;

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
  void didUpdateWidget(covariant SbTypingIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _controller.duration = widget.duration.isNegative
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
    final theme = Theme.of(context);
    final dotColor = widget.color ?? theme.colorScheme.primary;
    final double size = _safeSize(widget.size);
    final spacing = size * 0.8;

    return Semantics(
      label: widget.semanticLabel ?? 'Typing',
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (index) {
              // Offset the animation for each dot
              final offset = index * 0.2;
              double progress = (_controller.value + offset) % 1.0;

              // Create a bouncing sine wave motion
              final yOffset = math.sin(progress * math.pi * 2) * (size * 0.5);

              return Container(
                margin: EdgeInsets.only(right: index < 2 ? spacing : 0),
                child: Transform.translate(
                  offset: Offset(0, -yOffset.abs()),
                  child: Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      color: dotColor.withValues(
                        alpha: 0.3 + (0.7 * yOffset.abs() / (size * 0.5)),
                      ),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}
