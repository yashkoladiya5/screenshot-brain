import 'package:flutter/material.dart';
import 'dart:math' as math;

/// A tap-ripple wrapper: tapping anywhere on [child] spawns a circular
/// [rippleColor] ripple at the touch point that expands with an
/// ease-out-cubic curve to the farthest corner over [rippleDuration] while
/// its opacity decays, drawn as a faint 2 px stroke and 20% fill under
/// [child].
///
/// At most [maxRipples] ripples (clamped 1-50; a non-positive value spawns
/// none) exist at once — the oldest is evicted and disposed. Taps still
/// reach the child (translucent hit testing). Under reduced motion no
/// ripples spawn. A non-positive [rippleDuration] is clamped to 1 ms so the
/// controller can tick.
class SbWaterRippleEffect extends StatefulWidget {
  /// The content drawn over the ripples.
  final Widget child;

  /// Color of the ripple strokes and fills; defaults to cyan accent.
  final Color rippleColor;

  /// Maximum simultaneous ripples; clamped to 1-50, defaults to 5.
  final int maxRipples;

  /// Length of one ripple's expansion and fade; defaults to 2 seconds.
  final Duration rippleDuration;

  const SbWaterRippleEffect({
    super.key,
    required this.child,
    this.rippleColor = Colors.cyanAccent,
    this.maxRipples = 5,
    this.rippleDuration = const Duration(seconds: 2),
  });

  @override
  State<SbWaterRippleEffect> createState() => _SbWaterRippleEffectState();
}

class _SbWaterRippleEffectState extends State<SbWaterRippleEffect>
    with TickerProviderStateMixin {
  final List<_RippleData> _ripples = [];
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  void _handleTap(TapUpDetails details) {
    if (!mounted) return;
    // A zero/negative budget would remove the ripple that was just added
    // and then try to animate its disposed controller. A pathological
    // budget (tap-spamming a 10000-ripple widget) would create a controller
    // per tap and never evict any; cap it like the other particle systems.
    final maxRipples = widget.maxRipples.clamp(1, 50);
    if (_reduceMotion || widget.maxRipples <= 0) return;

    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final Size size = renderBox.size;
    final Offset localPosition = renderBox.globalToLocal(
      details.globalPosition,
    );

    final double maxRadius = math.sqrt(
      math.pow(math.max(localPosition.dx, size.width - localPosition.dx), 2) +
          math.pow(
            math.max(localPosition.dy, size.height - localPosition.dy),
            2,
          ),
    );

    final controller = AnimationController(
      vsync: this,
      duration: widget.rippleDuration <= Duration.zero
          ? const Duration(milliseconds: 1)
          : widget.rippleDuration,
    );

    final ripple = _RippleData(
      position: localPosition,
      controller: controller,
      maxRadius: maxRadius,
    );

    setState(() {
      _ripples.add(ripple);
      if (_ripples.length > maxRipples) {
        final oldRipple = _ripples.removeAt(0);
        oldRipple.controller.dispose();
      }
    });

    controller.forward().then((_) {
      // The max-ripples cap may already have evicted (and disposed) this
      // ripple; disposing twice asserts.
      if (!mounted || !_ripples.contains(ripple)) return;
      setState(() {
        _ripples.remove(ripple);
      });
      controller.dispose();
    });
  }

  @override
  void dispose() {
    for (var ripple in _ripples) {
      ripple.controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapUp: _handleTap,
      behavior: HitTestBehavior.translucent,
      child: Stack(
        fit: StackFit.expand,
        children: [
          for (var ripple in _ripples)
            AnimatedBuilder(
              animation: ripple.controller,
              builder: (context, child) {
                final double progress = Curves.easeOutCubic.transform(
                  ripple.controller.value,
                );
                final double opacity =
                    1.0 - Curves.easeInQuint.transform(ripple.controller.value);
                final double currentRadius = ripple.maxRadius * progress;

                return Positioned(
                  left: ripple.position.dx - currentRadius,
                  top: ripple.position.dy - currentRadius,
                  child: Container(
                    width: currentRadius * 2,
                    height: currentRadius * 2,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: widget.rippleColor.withValues(
                          alpha: opacity * 0.8,
                        ),
                        width: 2.0,
                      ),
                      color: widget.rippleColor.withValues(
                        alpha: opacity * 0.2,
                      ),
                    ),
                  ),
                );
              },
            ),
          widget.child,
        ],
      ),
    );
  }
}

class _RippleData {
  final Offset position;
  final AnimationController controller;
  final double maxRadius;

  _RippleData({
    required this.position,
    required this.controller,
    required this.maxRadius,
  });
}
