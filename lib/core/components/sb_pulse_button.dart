import 'package:flutter/material.dart';

/// A button with expanding pulse rings: three [pulseColor] circles stagger
/// out from the centre (phases 0, 0.33 and 0.66) on a [duration] loop,
/// each expanding to 2.5x [radius] while fading to transparent, painted
/// behind [child] inside a repaint boundary.
///
/// A zero or negative [duration] is clamped to 1 ms because `repeat()`
/// asserts; changing it re-targets the loop. Under reduced motion the
/// pulses freeze mid-cycle. A negative [radius] renders as zero. Tapping
/// invokes [onPressed]; screen readers hear a button labelled
/// [semanticLabel] (or the child's text).
class SbPulseButton extends StatefulWidget {
  /// The content drawn over the pulses.
  final Widget child;

  /// Invoked when the button is tapped.
  final VoidCallback onPressed;

  /// Color of the pulse rings; defaults to blue accent.
  final Color pulseColor;

  /// Base radius of the rings; defaults to 30 and clamps negatives to zero.
  final double radius;

  /// Length of one full pulse cycle; defaults to 2 seconds and is floored
  /// at 1 ms.
  final Duration duration;

  /// Accessibility label; child text is read when omitted.
  final String? semanticLabel;

  const SbPulseButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.pulseColor = Colors.blueAccent,
    this.radius = 30.0,
    this.duration = const Duration(seconds: 2),
    this.semanticLabel,
  });

  @override
  State<SbPulseButton> createState() => _SbPulseButtonState();
}

class _SbPulseButtonState extends State<SbPulseButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      // A zero/negative duration makes `repeat()` assert; clamp to one
      // millisecond so a misconfigured duration still animates.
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
      _controller
        ..stop()
        ..value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(SbPulseButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _controller.duration = widget.duration <= Duration.zero
          ? const Duration(milliseconds: 1)
          : widget.duration;
      if (!_reduceMotion && !_controller.isAnimating) _controller.repeat();
    }
  }

  @override
  Widget build(BuildContext context) {
    final radius = widget.radius < 0 ? 0.0 : widget.radius;
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      onTap: widget.onPressed,
      child: GestureDetector(
        onTap: widget.onPressed,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            // Calculate three rings of pulses staggered by time
            final double phase1 = _controller.value;
            final double phase2 = (phase1 + 0.33) % 1.0;
            final double phase3 = (phase1 + 0.66) % 1.0;

            // Isolate the repainting pulse from the child subtree: the
            // painter changes every frame while the label does not.
            return RepaintBoundary(
              child: CustomPaint(
                painter: _PulsePainter(
                  color: widget.pulseColor,
                  radius: radius,
                  phases: [phase1, phase2, phase3],
                ),
                child: widget.child,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PulsePainter extends CustomPainter {
  final Color color;
  final double radius;
  final List<double> phases;

  _PulsePainter({
    required this.color,
    required this.radius,
    required this.phases,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    for (var phase in phases) {
      // Phase 0.0 -> 1.0
      // Radius expands from 0 to 2x the base radius
      final currentRadius = radius + (radius * phase * 1.5);

      // Opacity fades out as it expands (1.0 -> 0.0)
      final opacity = (1.0 - phase).clamp(0.0, 1.0);

      final Paint paint = Paint()
        ..color = color.withValues(alpha: opacity * 0.5)
        ..style = PaintingStyle.fill;

      canvas.drawCircle(center, currentRadius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PulsePainter oldDelegate) => true;
}
