import 'package:flutter/material.dart';

class SbBouncingLoader extends StatefulWidget {
  final Color? color;
  final double size;
  final int dotCount;
  final Duration duration;

  /// Accessibility label announced while the loader spins.
  final String semanticLabel;

  const SbBouncingLoader({
    super.key,
    this.color,
    this.size = 12.0,
    this.dotCount = 3,
    this.duration = const Duration(milliseconds: 1200),
    this.semanticLabel = 'Loading',
  });

  @override
  State<SbBouncingLoader> createState() => _SbBouncingLoaderState();
}

class _SbBouncingLoaderState extends State<SbBouncingLoader>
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
      // A still, mid-bounce frame keeps the three-dot shape legible without
      // a looping animation for users who asked for reduced motion.
      _controller
        ..stop()
        ..value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant SbBouncingLoader oldWidget) {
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
    final theme = Theme.of(context);
    final dotColor = widget.color ?? theme.colorScheme.primary;

    final dots = widget.dotCount.clamp(1, 8);
    final size = widget.size.isFinite && widget.size > 0 ? widget.size : 0.0;
    final label = widget.semanticLabel.trim();
    return Semantics(
      label: label.isEmpty ? null : label,
      liveRegion: true,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(dots, (index) {
          // Calculate the timing for each dot
          // We want them to bounce sequentially
          final delay = (index / dots) * 0.5; // Offset start times

          final animation =
              TweenSequence([
                TweenSequenceItem(
                  tween: Tween(
                    begin: 0.0,
                    end: -size,
                  ).chain(CurveTween(curve: Curves.easeOutQuad)),
                  weight: 30,
                ),
                TweenSequenceItem(
                  tween: Tween(
                    begin: -size,
                    end: 0.0,
                  ).chain(CurveTween(curve: Curves.easeInQuad)),
                  weight: 30,
                ),
                TweenSequenceItem(
                  tween: ConstantTween(0.0),
                  weight: 40, // Pause at the bottom
                ),
              ]).animate(
                CurvedAnimation(
                  parent: _controller,
                  curve: Interval(
                    delay,
                    1.0, // Each dot finishes its animation within the full cycle
                    curve: Curves.linear,
                  ),
                ),
              );

          return AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(0, animation.value),
                child: Container(
                  width: size,
                  height: size,
                  margin: EdgeInsets.symmetric(horizontal: size * 0.3),
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      // Add a small shadow that gets larger as the dot jumps up
                      BoxShadow(
                        color: dotColor.withValues(alpha: 0.3),
                        blurRadius: (animation.value.abs() / 2) + 2,
                        offset: Offset(0, (animation.value.abs() / 2) + 2),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        }),
      ),
    );
  }
}
