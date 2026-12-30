import 'package:flutter/material.dart';

/// A small status pill: [text] in 10 px bold [textColor] on a
/// [backgroundColor] rounded fill, optionally pulsing.
///
/// With [isPulsing] (and motion enabled) the badge breathes between 0.8 and
/// 1.0 scale on a 1 s loop; the ticker stops the moment reduced motion turns
/// on, even mid-session. The badge is wrapped in a repaint boundary and
/// announced to screen readers with [semanticLabel] (default the visible
/// text), with its own text excluded.
class SbPillBadge extends StatelessWidget {
  /// The badge text, rendered in small bold type.
  final String text;

  /// Fill color of the pill; defaults to red.
  final Color backgroundColor;

  /// Color of the text; defaults to white.
  final Color textColor;

  /// Whether the badge pulses on a loop; defaults to false.
  final bool isPulsing;

  /// Accessibility label; defaults to [text].
  final String? semanticLabel;

  const SbPillBadge({
    super.key,
    required this.text,
    this.backgroundColor = Colors.red,
    this.textColor = Colors.white,
    this.isPulsing = false,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    Widget badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: textColor,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );

    final labelled = Semantics(
      label: semanticLabel ?? text,
      excludeSemantics: true,
      child: RepaintBoundary(child: badge),
    );
    if (isPulsing && !reduceMotion) {
      return _PulsingWrapper(child: labelled);
    }
    return labelled;
  }
}

class _PulsingWrapper extends StatefulWidget {
  final Widget child;
  const _PulsingWrapper({required this.child});

  @override
  State<_PulsingWrapper> createState() => _PulsingWrapperState();
}

class _PulsingWrapperState extends State<_PulsingWrapper>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..repeat(reverse: true);
    _animation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The wrapper is only built while motion is enabled, but the setting can
    // flip mid-session; stop the ticker instead of pulsing off-screen.
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(scale: _animation, child: widget.child);
  }
}
