import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../design/tokens.dart';

class SbAnimatedHamburger extends StatefulWidget {
  final bool isOpen;
  final VoidCallback onPressed;
  final Color color;
  final double size;
  final Duration duration;

  const SbAnimatedHamburger({
    super.key,
    required this.isOpen,
    required this.onPressed,
    this.color = Colors.black87,
    this.size = 24.0,
    this.duration = SBAnimations.slow,
  });

  @override
  State<SbAnimatedHamburger> createState() => _SbAnimatedHamburgerState();
}

class _SbAnimatedHamburgerState extends State<SbAnimatedHamburger>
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
      value: widget.isOpen ? 1.0 : 0.0,
    );
  }

  static double _safeSize(double size) =>
      size.isFinite && size > 0 ? size.clamp(8.0, 200.0) : 24.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void didUpdateWidget(SbAnimatedHamburger oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _controller.duration = widget.duration.isNegative
          ? const Duration(milliseconds: 1)
          : widget.duration;
    }
    if (widget.isOpen != oldWidget.isOpen) {
      if (_reduceMotion) {
        _controller.value = widget.isOpen ? 1.0 : 0.0;
      } else if (widget.isOpen) {
        _controller.forward();
      } else {
        _controller.reverse();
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
    // A negative/NaN size asserted inside the SizedBox and produced a NaN
    // strokeWidth for the bar containers.
    final double size = _safeSize(widget.size);
    final double strokeWidth = size / 10;

    return Semantics(
      button: true,
      expanded: widget.isOpen,
      label: widget.isOpen ? 'Close menu' : 'Open menu',
      onTap: widget.onPressed,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: widget.onPressed,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: size,
          height: size,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final double progress = Curves.easeInOutCubic.transform(
                _controller.value,
              );

              return Stack(
                alignment: Alignment.center,
                children: [
                  // Top Bar (Rotates down to form \ of X)
                  Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..translateByDouble(
                        0.0,
                        // Move down to center
                        (size / 3) * progress,
                        0.0,
                        1.0,
                      )
                      ..rotateZ(progress * math.pi / 4),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Container(
                        height: strokeWidth,
                        width: size,
                        decoration: BoxDecoration(
                          color: widget.color,
                          borderRadius: BorderRadius.circular(strokeWidth / 2),
                        ),
                      ),
                    ),
                  ),

                  // Middle Bar (Fades out and scales down)
                  Transform.scale(
                    scale: 1.0 - progress,
                    child: Opacity(
                      opacity: 1.0 - progress,
                      child: Align(
                        alignment: Alignment.center,
                        child: Container(
                          height: strokeWidth,
                          width: size,
                          decoration: BoxDecoration(
                            color: widget.color,
                            borderRadius: BorderRadius.circular(
                              strokeWidth / 2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Bottom Bar (Rotates up to form / of X)
                  Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..translateByDouble(
                        0.0,
                        // Move up to center
                        -(size / 3) * progress,
                        0.0,
                        1.0,
                      )
                      ..rotateZ(-progress * math.pi / 4),
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        height: strokeWidth,
                        width: size,
                        decoration: BoxDecoration(
                          color: widget.color,
                          borderRadius: BorderRadius.circular(strokeWidth / 2),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
