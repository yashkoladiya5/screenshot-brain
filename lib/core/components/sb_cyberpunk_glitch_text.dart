import 'package:flutter/material.dart';
import 'dart:math' as math;

/// Cyberpunk glitch text: while [isGlitching] is true, [text] is drawn with
/// a cyan copy shifted left and a pink copy shifted right (each jittering up
/// to 3 px plus a small vertical drift), plus the main text randomly kicked
/// sideways or down, re-randomised every 300 ms.
///
/// With [isGlitching] false (or under reduced motion) the plain text is
/// drawn instead. [style] defaults to bold 40 px white. Screen readers hear
/// [text] once, not the glitch layers.
class SbCyberpunkGlitchText extends StatefulWidget {
  /// The text to display and glitch.
  final String text;

  /// Style applied to the main text layers; defaults to bold 40 px white.
  final TextStyle? style;

  /// Whether the glitch effect is active; defaults to true.
  final bool isGlitching;

  const SbCyberpunkGlitchText({
    super.key,
    required this.text,
    this.style,
    this.isGlitching = true,
  });

  @override
  State<SbCyberpunkGlitchText> createState() => _SbCyberpunkGlitchTextState();
}

class _SbCyberpunkGlitchTextState extends State<SbCyberpunkGlitchText>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;
  final math.Random _random = math.Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      // Reduced motion keeps the text legible and steady instead of glitching.
      _controller
        ..stop()
        ..value = 0.0;
    } else if (widget.isGlitching && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(SbCyberpunkGlitchText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isGlitching != oldWidget.isGlitching) {
      if (widget.isGlitching && !_reduceMotion) {
        _controller.repeat(reverse: true);
      } else {
        _controller.stop();
        _controller.value = 0.0;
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
    final TextStyle textStyle =
        widget.style ??
        const TextStyle(
          fontSize: 40,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        );

    return Semantics(
      label: widget.text,
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          if (!widget.isGlitching || _controller.value == 0.0) {
            return Text(widget.text, style: textStyle);
          }

          final double jitter = _random.nextDouble() * 3.0;

          return Stack(
            children: [
              Transform.translate(
                offset: Offset(-2.0 - jitter, 0.0),
                child: Opacity(
                  opacity: 0.8,
                  child: Text(
                    widget.text,
                    style: textStyle.copyWith(color: Colors.cyanAccent),
                  ),
                ),
              ),

              Transform.translate(
                offset: Offset(2.0 + jitter, jitter * 0.5),
                child: Opacity(
                  opacity: 0.8,
                  child: Text(
                    widget.text,
                    style: textStyle.copyWith(color: Colors.pinkAccent),
                  ),
                ),
              ),

              ClipRect(
                child: Transform.translate(
                  offset: Offset(
                    _random.nextDouble() > 0.8 ? -jitter : 0,
                    _random.nextDouble() > 0.9 ? jitter : 0,
                  ),
                  child: Text(widget.text, style: textStyle),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
