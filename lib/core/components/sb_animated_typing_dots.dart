import 'package:flutter/material.dart';

/// A typing indicator: three [dotColor] dots inside a rounded bubble that
/// hop up and down in sequence, each dot's hop starting a fifth of
/// [animationDuration] after the previous one so the wave rolls forever.
///
/// Under reduced motion the dots freeze mid-hop. A non-positive
/// [animationDuration] is clamped to 1 ms because the controller asserts,
/// and non-finite [dotSize] values render as zero. The bubble is announced
/// to screen readers as a live region labelled [semanticLabel] (default
/// "Typing"); a blank label is announced as nothing.
class SbAnimatedTypingDots extends StatefulWidget {
  /// Color of the dots; defaults to grey.
  final Color dotColor;

  /// Diameter of each dot; defaults to 8.
  final double dotSize;

  /// Length of one full wave cycle; defaults to 1 second.
  final Duration animationDuration;

  /// Accessibility announcement for the otherwise decorative animation.
  final String semanticLabel;

  const SbAnimatedTypingDots({
    super.key,
    this.dotColor = Colors.grey,
    this.dotSize = 8.0,
    this.animationDuration = const Duration(milliseconds: 1000),
    this.semanticLabel = 'Typing',
  });

  @override
  State<SbAnimatedTypingDots> createState() => _SbAnimatedTypingDotsState();
}

class _SbAnimatedTypingDotsState extends State<SbAnimatedTypingDots>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _dot1Animation;
  late Animation<double> _dot2Animation;
  late Animation<double> _dot3Animation;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.animationDuration <= Duration.zero
          ? const Duration(milliseconds: 1)
          : widget.animationDuration,
    );

    _dot1Animation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.4, curve: Curves.easeInOutSine),
      ),
    );

    _dot2Animation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.2, 0.6, curve: Curves.easeInOutSine),
      ),
    );

    _dot3Animation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.4, 0.8, curve: Curves.easeInOutSine),
      ),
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
  void didUpdateWidget(SbAnimatedTypingDots oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animationDuration != oldWidget.animationDuration) {
      _controller.duration = widget.animationDuration <= Duration.zero
          ? const Duration(milliseconds: 1)
          : widget.animationDuration;
      if (!_reduceMotion) _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildDot(Animation<double> animation, double dotSize) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        double value = animation.value;
        double displacement = 0;

        if (value > 0 && value < 0.5) {
          displacement = (value * 2) * -10.0;
        } else if (value >= 0.5 && value < 1.0) {
          displacement = ((1.0 - value) * 2) * -10.0;
        }

        return Transform.translate(
          offset: Offset(0, displacement),
          child: Container(
            width: dotSize,
            height: dotSize,
            decoration: BoxDecoration(
              color: widget.dotColor,
              shape: BoxShape.circle,
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final dotSize = widget.dotSize.isFinite && widget.dotSize > 0
        ? widget.dotSize
        : 0.0;
    final label = widget.semanticLabel.trim();
    return Semantics(
      label: label.isEmpty ? null : label,
      liveRegion: true,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildDot(_dot1Animation, dotSize),
            const SizedBox(width: 6),
            _buildDot(_dot2Animation, dotSize),
            const SizedBox(width: 6),
            _buildDot(_dot3Animation, dotSize),
          ],
        ),
      ),
    );
  }
}
