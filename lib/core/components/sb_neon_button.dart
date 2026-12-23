import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbNeonButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onPressed;
  final Color neonColor;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final bool isPulsing;

  /// Disables the button and stops the pulse animation.
  final bool enabled;

  const SbNeonButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.neonColor = Colors.cyanAccent,
    this.borderRadius = SBRadius.md,
    this.padding = const EdgeInsets.symmetric(
      horizontal: SBSpacing.xl,
      vertical: SBSpacing.md,
    ),
    this.isPulsing = true,
    this.enabled = true,
  });

  @override
  State<SbNeonButton> createState() => _SbNeonButtonState();
}

class _SbNeonButtonState extends State<SbNeonButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _glowAnimation;
  bool _isHovered = false;
  bool _isPressed = false;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _glowAnimation = Tween<double>(
      begin: 0.6,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      // A steady glow at its mid-point keeps the neon look without pulsing.
      _controller
        ..stop()
        ..value = 0.5;
    } else if (widget.enabled && widget.isPulsing && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(SbNeonButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPulsing != oldWidget.isPulsing ||
        widget.enabled != oldWidget.enabled) {
      if (widget.enabled && widget.isPulsing && !_reduceMotion) {
        _controller.repeat(reverse: true);
      } else {
        _controller.stop();
        _controller.value = 0.6;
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
    // A negative/NaN radius asserted inside BorderRadius.circular.
    final radius = widget.borderRadius.isFinite && widget.borderRadius > 0
        ? widget.borderRadius
        : 0.0;
    return AnimatedBuilder(
      animation: _glowAnimation,
      builder: (context, child) {
        final glowIntensity = _isPressed
            ? 1.5
            : (_isHovered ? 1.2 : _glowAnimation.value);

        return Semantics(
          button: true,
          enabled: widget.enabled,
          onTap: widget.enabled ? widget.onPressed : null,
          child: MouseRegion(
            onEnter: widget.enabled
                ? (_) => setState(() => _isHovered = true)
                : null,
            onExit: widget.enabled
                ? (_) => setState(() => _isHovered = false)
                : null,
            child: GestureDetector(
              onTapDown: widget.enabled
                  ? (_) => setState(() => _isPressed = true)
                  : null,
              onTapUp: widget.enabled
                  ? (_) {
                      setState(() => _isPressed = false);
                      widget.onPressed();
                    }
                  : null,
              onTapCancel: widget.enabled
                  ? () => setState(() => _isPressed = false)
                  : null,
              child: Opacity(
                opacity: widget.enabled ? 1 : 0.5,
                child: AnimatedContainer(
                  duration: _reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 150),
                  curve: Curves.easeOut,
                  padding: widget.padding,
                  decoration: BoxDecoration(
                    color: Colors
                        .transparent, // Neon is usually hollow or dark inside
                    borderRadius: BorderRadius.circular(radius),
                    border: Border.all(
                      color: widget.neonColor.withValues(alpha: 0.8),
                      width: 2.0,
                    ),
                    boxShadow: [
                      // Outer Glow
                      BoxShadow(
                        color: widget.neonColor.withValues(
                          alpha: 0.4 * glowIntensity,
                        ),
                        blurRadius: 15.0 * glowIntensity,
                        spreadRadius: 2.0 * glowIntensity,
                      ),
                      BoxShadow(
                        color: widget.neonColor.withValues(
                          alpha: 0.2 * glowIntensity,
                        ),
                        blurRadius: 30.0 * glowIntensity,
                        spreadRadius: 5.0 * glowIntensity,
                      ),
                      // Inner Glow — BoxShadow has no `inset` flag in this SDK,
                      // but BlurStyle.inner paints a shadow that fades inward,
                      // which is exactly the neon inner-glow we want (the box
                      // fill is transparent, so nothing covers it).
                      BoxShadow(
                        color: widget.neonColor.withValues(
                          alpha: 0.3 * glowIntensity,
                        ),
                        blurRadius: 10.0,
                        blurStyle: BlurStyle.inner,
                      ),
                    ],
                  ),
                  child: DefaultTextStyle(
                    style: TextStyle(
                      color: widget.neonColor, // Match text to neon color
                      fontWeight: FontWeight.bold,
                      shadows: [
                        Shadow(
                          color: widget.neonColor.withValues(alpha: 0.8),
                          blurRadius: 8.0,
                        ),
                      ],
                    ),
                    child: widget.child,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
