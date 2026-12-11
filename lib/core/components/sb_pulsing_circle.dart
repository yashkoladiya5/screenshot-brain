import 'package:flutter/material.dart';

class SbPulsingCircle extends StatefulWidget {
  final double size;
  final Color color;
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
