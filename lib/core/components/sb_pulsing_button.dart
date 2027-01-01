import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A button with a pulsing halo: two translucent copies of the pill expand
/// outward — the first to 1 + spread/20 and fading from 0.6, the second to
/// half that reach — on a [duration] loop with an ease-out-cubic curve,
/// behind the real button.
///
/// [pulseSpread] is clamped to 0-80 px (non-finite falls back to 20) and a
/// zero or negative [duration] is clamped to 1 ms. [enabled] false dims the
/// whole button to 50% and ignores taps; [color] defaults to the theme's
/// primary. Under reduced motion the pulse freezes mid-cycle. The button is
/// announced with [semanticLabel], its enabled state and the child's content
/// styled in on-primary bold.
class SbPulsingButton extends StatefulWidget {
  /// The button label/content.
  final Widget child;

  /// Invoked when the button is tapped.
  final VoidCallback onPressed;

  /// Fill color of the pill and halo; defaults to the theme's primary.
  final Color? color;

  /// Corner radius; defaults to fully rounded.
  final double borderRadius;

  /// Padding around the content; defaults to xl horizontal, md vertical.
  final EdgeInsetsGeometry padding;

  /// Maximum spread of the halo in pixels; defaults to 20, clamped to
  /// 0-80.
  final double pulseSpread;

  /// Length of one pulse cycle; defaults to 1500 ms and is floored at 1 ms.
  final Duration duration;

  /// Screen-reader label for the button.
  final String? semanticLabel;

  /// Disables the button.
  final bool enabled;

  const SbPulsingButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.color,
    this.borderRadius = SBRadius.full,
    this.padding = const EdgeInsets.symmetric(
      horizontal: SBSpacing.xl,
      vertical: SBSpacing.md,
    ),
    this.pulseSpread = 20.0,
    this.duration = const Duration(milliseconds: 1500),
    this.semanticLabel,
    this.enabled = true,
  });

  @override
  State<SbPulsingButton> createState() => _SbPulsingButtonState();
}

class _SbPulsingButtonState extends State<SbPulsingButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  static Duration _safeDuration(Duration value) =>
      value <= Duration.zero ? const Duration(milliseconds: 1) : value;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _safeDuration(widget.duration),
    );

    _buildAnimations();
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

  void _buildAnimations() {
    final spread = widget.pulseSpread.isFinite
        ? widget.pulseSpread.clamp(0.0, 80.0)
        : 20.0;
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.0 + (spread / 20.0),
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _opacityAnimation = Tween<double>(
      begin: 0.6,
      end: 0.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  }

  @override
  void didUpdateWidget(covariant SbPulsingButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _controller.duration = _safeDuration(widget.duration);
    }
    if (widget.duration != oldWidget.duration ||
        widget.pulseSpread != oldWidget.pulseSpread) {
      _buildAnimations();
      if (!_reduceMotion && !_controller.isAnimating) _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final buttonColor = widget.color ?? theme.colorScheme.primary;
    final radius = widget.borderRadius.isFinite && widget.borderRadius > 0
        ? widget.borderRadius
        : 0.0;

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
            animation: _controller,
            builder: (context, child) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  // Pulse Ring 1
                  Transform.scale(
                    scale: _scaleAnimation.value,
                    child: Opacity(
                      opacity: _opacityAnimation.value,
                      child: Container(
                        decoration: BoxDecoration(
                          color: buttonColor,
                          borderRadius: BorderRadius.circular(radius),
                        ),
                        // We need to size this based on the child, so we use a trick:
                        // Paint a copy of the button layout but invisible
                        child: Padding(
                          padding: widget.padding,
                          child: Opacity(opacity: 0.0, child: widget.child),
                        ),
                      ),
                    ),
                  ),

                  // Pulse Ring 2 (delayed)
                  Transform.scale(
                    scale: 1.0 + ((_scaleAnimation.value - 1.0) * 0.5),
                    child: Opacity(
                      opacity: (_opacityAnimation.value * 1.5).clamp(0.0, 1.0),
                      child: Container(
                        decoration: BoxDecoration(
                          color: buttonColor,
                          borderRadius: BorderRadius.circular(radius),
                        ),
                        child: Padding(
                          padding: widget.padding,
                          child: Opacity(opacity: 0.0, child: widget.child),
                        ),
                      ),
                    ),
                  ),

                  // Actual Button
                  Container(
                    decoration: BoxDecoration(
                      color: buttonColor,
                      borderRadius: BorderRadius.circular(radius),
                      boxShadow: [
                        BoxShadow(
                          color: buttonColor.withValues(alpha: 0.4),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: widget.enabled ? widget.onPressed : null,
                        borderRadius: BorderRadius.circular(radius),
                        child: Padding(
                          padding: widget.padding,
                          child: DefaultTextStyle(
                            style:
                                theme.textTheme.labelLarge?.copyWith(
                                  color: theme.colorScheme.onPrimary,
                                  fontWeight: FontWeight.bold,
                                ) ??
                                TextStyle(
                                  color: theme.colorScheme.onPrimary,
                                  fontWeight: FontWeight.bold,
                                ),
                            child: widget.child,
                          ),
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
