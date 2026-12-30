import 'package:flutter/material.dart';

/// A number that eases from its previous [value] to the new one whenever
/// [value] changes, over [duration] with an ease-out curve.
///
/// Retargeting mid-flight restarts from the value currently on screen so it
/// never snaps backwards; a negative [duration] is clamped to 1 ms because
/// the controller asserts. Under reduced motion the value jumps straight to
/// the target. The final value is announced to screen readers as a live
/// region.
class SbAnimatedCounterText extends StatefulWidget {
  /// The number to display and animate toward.
  final int value;

  /// Text style for the digits; defaults to headline medium.
  final TextStyle? textStyle;

  /// Length of one transition; defaults to 500 ms.
  final Duration duration;

  const SbAnimatedCounterText({
    super.key,
    required this.value,
    this.textStyle,
    this.duration = const Duration(milliseconds: 500),
  });

  @override
  State<SbAnimatedCounterText> createState() => _SbAnimatedCounterTextState();
}

class _SbAnimatedCounterTextState extends State<SbAnimatedCounterText>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  int _oldValue = 0;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _oldValue = widget.value;
    // AnimationController asserts on a negative duration; clamp it.
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration.isNegative
          ? const Duration(milliseconds: 1)
          : widget.duration,
    );
    _animation = Tween<double>(
      begin: _oldValue.toDouble(),
      end: widget.value.toDouble(),
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion && !_reduceMotion) {
      // Turning motion off mid-flight used to leave the counter frozen
      // halfway; jump to the final value instead.
      _controller.value = 1.0;
    }
    _reduceMotion = reduceMotion;
  }

  @override
  void didUpdateWidget(SbAnimatedCounterText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _controller.duration = widget.duration.isNegative
          ? const Duration(milliseconds: 1)
          : widget.duration;
    }
    if (oldWidget.value != widget.value) {
      _oldValue = oldWidget.value;
      // Start from the value currently on screen so a retarget mid-flight
      // does not snap back to the previous target.
      final from = _animation.value;
      _animation = Tween<double>(begin: from, end: widget.value.toDouble())
          .animate(
            CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
          );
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
    return Semantics(
      liveRegion: true,
      label: '${widget.value}',
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          // We use string interpolation to show the exact integer value mid-animation
          final int displayValue = _animation.value.round();
          return Text(
            '$displayValue',
            style:
                widget.textStyle ?? Theme.of(context).textTheme.headlineMedium,
          );
        },
      ),
    );
  }
}
