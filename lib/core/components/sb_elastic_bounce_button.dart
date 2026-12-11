import 'package:flutter/material.dart';

class SbElasticBounceButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onPressed;
  final double scaleFactor;
  final Duration duration;

  /// Accessibility label; child text is read when omitted.
  final String? semanticLabel;

  /// Disables taps and dims the button.
  final bool enabled;

  const SbElasticBounceButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.scaleFactor = 0.85,
    this.duration = const Duration(milliseconds: 150),
    this.semanticLabel,
    this.enabled = true,
  });

  @override
  State<SbElasticBounceButton> createState() => _SbElasticBounceButtonState();
}

class _SbElasticBounceButtonState extends State<SbElasticBounceButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  static Duration _safeDuration(Duration value) =>
      value.isNegative ? Duration.zero : value;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _safeDuration(widget.duration),
    );

    _buildScale();
  }

  double get _safeScale =>
      widget.scaleFactor.isFinite ? widget.scaleFactor.clamp(0.5, 1.5) : 0.85;

  void _buildScale() {
    _scaleAnimation = Tween<double>(begin: 1.0, end: _safeScale).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.elasticOut,
      ),
    );
  }

  @override
  void didUpdateWidget(covariant SbElasticBounceButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _controller.duration = _safeDuration(widget.duration);
    }
    if (widget.scaleFactor != oldWidget.scaleFactor) _buildScale();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    if (!widget.enabled) return;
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
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.semanticLabel,
      child: Opacity(
        opacity: widget.enabled ? 1 : 0.5,
        child: GestureDetector(
          onTapDown: _onTapDown,
          onTapUp: _onTapUp,
          onTapCancel: _onTapCancel,
          behavior: HitTestBehavior.opaque,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Transform.scale(
                scale: reduceMotion ? 1.0 : _scaleAnimation.value,
                child: widget.child,
              );
            },
          ),
        ),
      ),
    );
  }
}
