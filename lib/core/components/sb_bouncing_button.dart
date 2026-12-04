import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SbBouncingButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onPressed;
  final double scaleFactor;
  final Duration duration;

  /// When false the button ignores taps and dims its child.
  final bool enabled;

  /// Haptic feedback on press, on platforms that support it.
  final bool enableHaptics;

  const SbBouncingButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.scaleFactor = 0.95,
    this.duration = const Duration(milliseconds: 150),
    this.enabled = true,
    this.enableHaptics = true,
  });

  @override
  State<SbBouncingButton> createState() => _SbBouncingButtonState();
}

class _SbBouncingButtonState extends State<SbBouncingButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: widget.scaleFactor,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant SbBouncingButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Both the press duration and the target scale were captured in
    // initState, so a parent that changed either afterwards kept the old
    // bounce: the tween is rebuilt here, and the controller picks up the new
    // duration for the next press.
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }
    if (oldWidget.scaleFactor != widget.scaleFactor) {
      _scaleAnimation = Tween<double>(
        begin: 1.0,
        end: widget.scaleFactor,
      ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    }
  }

  void _onTapDown(TapDownDetails details) {
    if (!widget.enabled) return;
    if (widget.enableHaptics) HapticFeedback.selectionClick();
    _controller.forward();
  }

  void _onTapUp(TapUpDetails details) {
    if (!widget.enabled) return;
    _controller.reverse();
    widget.onPressed();
  }

  void _onTapCancel() {
    if (!widget.enabled) return;
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: widget.enabled,
      child: GestureDetector(
        onTapDown: _onTapDown,
        onTapUp: _onTapUp,
        onTapCancel: _onTapCancel,
        behavior: HitTestBehavior.opaque,
        child: AnimatedOpacity(
          duration: widget.duration,
          opacity: widget.enabled ? 1 : 0.5,
          child: ScaleTransition(scale: _scaleAnimation, child: widget.child),
        ),
      ),
    );
  }
}
