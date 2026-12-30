import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../design/tokens.dart';

/// An animated hamburger button: its three bars converge into an X as
/// [isOpen] turns true, and back again when it turns false, over [duration]
/// with an ease-in-out curve.
///
/// Tapping the button invokes [onPressed]; the host drives [isOpen]. Under
/// reduced motion the state snaps instead of animating. A negative
/// [duration] is clamped to 1 ms because the controller asserts, and
/// non-finite or extreme [size] values are clamped to 8-200 (default 24).
/// Screen readers see a button labelled "Open menu"/"Close menu" whose
/// expanded state tracks [isOpen].
class SbAnimatedHamburger extends StatefulWidget {
  /// Whether the icon shows the X (menu open) state.
  final bool isOpen;

  /// Invoked when the icon is tapped.
  final VoidCallback onPressed;

  /// Color of the bars; defaults to black87.
  final Color color;

  /// Side length of the icon box; defaults to 24 and is clamped to
  /// 8-200.
  final double size;

  /// Length of the open/close transition; defaults to [SBAnimations.slow].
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
