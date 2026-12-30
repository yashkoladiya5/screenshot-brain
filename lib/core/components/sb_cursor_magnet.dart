import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// A button whose [child] is magnetically pulled toward the hovering
/// cursor: while the pointer is over the widget, the child translates up to
/// [attractionStrength] pixels toward it (smoothed over 150 ms), and springs
/// back over 300 ms when the pointer leaves.
///
/// The pull is scaled by the cursor's distance within [detectionRadius]
/// (a non-positive radius is treated as 1 px so the maths stays finite).
/// Under reduced motion the child never moves. Tapping invokes [onPressed]
/// and the widget is announced as a button.
class SbCursorMagnet extends StatefulWidget {
  /// The content that follows the cursor.
  final Widget child;

  /// Invoked when the widget is tapped.
  final VoidCallback onPressed;

  /// Maximum pixels the child moves toward the cursor; defaults to 20.
  final double attractionStrength;

  /// Distance over which cursor proximity is scaled; defaults to 100.
  final double detectionRadius;

  const SbCursorMagnet({
    super.key,
    required this.child,
    required this.onPressed,
    this.attractionStrength = 20.0,
    this.detectionRadius = 100.0,
  });

  @override
  State<SbCursorMagnet> createState() => _SbCursorMagnetState();
}

class _SbCursorMagnetState extends State<SbCursorMagnet>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  Offset _magneticOffset = Offset.zero;
  bool _isHovering = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    // Spring back animation when cursor leaves
    _controller.addListener(() {
      if (!_isHovering) {
        setState(() {
          _magneticOffset =
              Offset.lerp(_magneticOffset, Offset.zero, _controller.value) ??
              Offset.zero;
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onHover(PointerEvent event) {
    if (!mounted || _reduceMotion) return;

    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final size = renderBox.size;
    final localPosition = renderBox.globalToLocal(event.position);

    // Calculate center of the widget
    final Offset center = Offset(size.width / 2, size.height / 2);

    // Calculate distance from center to cursor
    final double dx = localPosition.dx - center.dx;
    final double dy = localPosition.dy - center.dy;

    // Calculate percentage based on detection radius. A zero radius (the
    // obvious way to disable the pull) divided to NaN, and clamp passes NaN
    // straight through, so the child was translated by NaN pixels.
    final radius = widget.detectionRadius <= 0 ? 1.0 : widget.detectionRadius;
    double percentX = (dx / radius).clamp(-1.0, 1.0);
    double percentY = (dy / radius).clamp(-1.0, 1.0);

    setState(() {
      _magneticOffset = Offset(
        percentX * widget.attractionStrength,
        percentY * widget.attractionStrength,
      );
    });
  }

  void _onEnter(PointerEnterEvent event) {
    if (_reduceMotion) return;
    _controller.stop();
    setState(() {
      _isHovering = true;
    });
  }

  void _onExit(PointerExitEvent event) {
    setState(() {
      _isHovering = false;
      if (_reduceMotion) {
        _magneticOffset = Offset.zero;
      }
    });
    if (_reduceMotion) return;
    // Trigger elastic snap back
    _controller.forward(from: 0.0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      onTap: widget.onPressed,
      child: MouseRegion(
        onEnter: _onEnter,
        onHover: _onHover,
        onExit: _onExit,
        child: GestureDetector(
          onTap: widget.onPressed,
          child: TweenAnimationBuilder<Offset>(
            // Smooth the immediate mouse jumps
            tween: Tween<Offset>(begin: Offset.zero, end: _magneticOffset),
            duration: _reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 150),
            curve: Curves.easeOutCubic,
            builder: (context, smoothedOffset, child) {
              return Transform.translate(offset: smoothedOffset, child: child);
            },
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
