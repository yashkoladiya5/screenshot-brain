import 'package:flutter/material.dart';

/// A button with a pulsing neon glow: the [child] sits inside a 30 px-rounded
/// box whose [glowColor] shadow breathes between 0.5 and 1.0 over a 2 s
/// ease-in-out-sine loop (alpha 0.5x, blur and spread scaled by the same
/// curve).
///
/// The pulse stops at its dimmest point when [enabled] is false (which also
/// dims the button to 50% and ignores taps) or under reduced motion.
/// Negative [blurRadius] or [spreadRadius] clamp to zero. Announced as a
/// button whose enabled state tracks [enabled] and labelled [semanticLabel]
/// (the child's text is read when omitted).
class SbGlowButton extends StatefulWidget {
  /// The button content drawn over the glow.
  final Widget child;

  /// Invoked when the button is tapped.
  final VoidCallback onPressed;

  /// Color of the pulsing glow; defaults to cyan accent.
  final Color glowColor;

  /// Maximum glow blur radius; defaults to 20.
  final double blurRadius;

  /// Maximum glow spread radius; defaults to 2.
  final double spreadRadius;

  /// Accessibility label; child text is read when omitted.
  final String? semanticLabel;

  /// Disables the button and dims the glow.
  final bool enabled;

  const SbGlowButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.glowColor = Colors.cyanAccent,
    this.blurRadius = 20.0,
    this.spreadRadius = 2.0,
    this.semanticLabel,
    this.enabled = true,
  });

  @override
  State<SbGlowButton> createState() => _SbGlowButtonState();
}

class _SbGlowButtonState extends State<SbGlowButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    _glowAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion || !widget.enabled) {
      _controller
        ..stop()
        ..value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(SbGlowButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A disabled button kept its glow animation ticking forever, burning a
    // frame every vsync for a state the user cannot interact with.
    if (!widget.enabled) {
      _controller.stop();
    } else if (!_reduceMotion && !_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final blur = widget.blurRadius < 0 ? 0.0 : widget.blurRadius;
    final spread = widget.spreadRadius < 0 ? 0.0 : widget.spreadRadius;
    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.semanticLabel,
      child: Opacity(
        opacity: widget.enabled ? 1 : 0.5,
        child: GestureDetector(
          onTap: widget.enabled ? widget.onPressed : null,
          behavior: HitTestBehavior.opaque,
          child: AnimatedBuilder(
            animation: _glowAnimation,
            builder: (context, child) {
              return Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30.0),
                  boxShadow: [
                    BoxShadow(
                      color: widget.glowColor.withValues(
                        alpha: 0.5 * _glowAnimation.value,
                      ),
                      blurRadius: blur * _glowAnimation.value,
                      spreadRadius: spread * _glowAnimation.value,
                    ),
                  ],
                ),
                child: widget.child,
              );
            },
          ),
        ),
      ),
    );
  }
}
