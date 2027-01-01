import 'package:flutter/material.dart';

/// A pulsing dot indicator: a solid [color] circle of half [size] with a
/// translucent ring that swells from 0.5x to 1.5x [size] and fades as it
/// grows, looping over [duration] with an ease-in-out curve.
///
/// A zero or negative [duration] is clamped to 1 ms so `repeat()` never
/// asserts; under reduced motion the pulse freezes mid-cycle. A non-finite
/// or non-positive [size] renders as zero. When [semanticLabel] is blank
/// the pulse is decorative; otherwise it is announced as a live region
/// labelled with it.
class SbPulsingCircle extends StatefulWidget {
  /// Diameter of the widest pulse ring; defaults to 24.
  final double size;

  /// Color of the dot and its ring; defaults to blue.
  final Color color;

  /// Length of one full pulse cycle; defaults to 1500 ms and is floored at
  /// 1 ms.
  final Duration duration;

  /// Optional accessibility label; null keeps the pulse decorative.
  final String? semanticLabel;

  const SbPulsingCircle({
    super.key,
    this.size = 24.0,
    this.color = Colors.blue,
    this.duration = const Duration(milliseconds: 1500),
    this.semanticLabel,
  });

  @override
  State<SbPulsingCircle> createState() => _SbPulsingCircleState();
}

class _SbPulsingCircleState extends State<SbPulsingCircle>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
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

    _animation = Tween<double>(
      begin: 0.5,
      end: 1.5,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      // Hold a single mid-pulse frame instead of breathing forever.
      _controller
        ..stop()
        ..value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(SbPulsingCircle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _controller.duration = widget.duration <= Duration.zero
          ? const Duration(milliseconds: 1)
          : widget.duration;
      if (!_reduceMotion) _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size.isFinite && widget.size > 0 ? widget.size : 0.0;
    final label = widget.semanticLabel?.trim();
    final pulse = AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            // Outer pulsing ring
            Container(
              width: size * _animation.value,
              height: size * _animation.value,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color.withValues(
                  alpha: (1.5 - _animation.value).clamp(0.0, 1.0) * 0.4,
                ),
              ),
            ),
            // Inner solid circle
            Container(
              width: size * 0.5,
              height: size * 0.5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color,
              ),
            ),
          ],
        );
      },
    );
    if (label == null || label.isEmpty) return pulse;
    return Semantics(label: label, liveRegion: true, child: pulse);
  }
}
