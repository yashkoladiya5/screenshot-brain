import 'package:flutter/material.dart';

class SbBouncingIcon extends StatefulWidget {
  final IconData icon;
  final double size;
  final Color? color;
  final double bounceHeight;
  final Duration duration;

  /// Accessibility label; the icon is otherwise silent to screen readers.
  final String? semanticLabel;

  const SbBouncingIcon({
    super.key,
    required this.icon,
    this.size = 24.0,
    this.color,
    this.bounceHeight = 8.0,
    this.duration = const Duration(milliseconds: 1000),
    this.semanticLabel,
  });

  @override
  State<SbBouncingIcon> createState() => _SbBouncingIconState();
}

class _SbBouncingIconState extends State<SbBouncingIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    // Non-finite or negative inputs asserted inside the ticker / Icon; clamp
    // them so the widget degrades instead of crashing.
    final duration = widget.duration.isNegative
        ? const Duration(milliseconds: 1000)
        : widget.duration;
    _controller = AnimationController(vsync: this, duration: duration)
      ..repeat(reverse: true);

    final bounceHeight = widget.bounceHeight.isFinite && widget.bounceHeight > 0
        ? widget.bounceHeight
        : 0.0;
    _animation = Tween<double>(begin: 0, end: bounceHeight).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final size = widget.size.isFinite && widget.size > 0 ? widget.size : 24.0;
    final icon = Icon(
      widget.icon,
      size: size,
      color: widget.color ?? Theme.of(context).colorScheme.primary,
    );
    return Semantics(
      label: widget.semanticLabel,
      child: reduceMotion
          ? icon
          : AnimatedBuilder(
              animation: _animation,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, -_animation.value),
                  child: child,
                );
              },
              child: icon,
            ),
    );
  }
}
