import 'package:flutter/material.dart';

/// Text where each grapheme bounces in sequence: letters hop up 15 px,
/// overshoot down 5 px and settle with an elastic curve, each starting
/// [letterDelay] after the previous one (total length 600 ms plus the
/// stagger).
///
/// With [autoPlay] the sequence plays on load and replays whenever [text],
/// [letterDelay] or [autoPlay] changes; tapping the text replays it too.
/// A negative [letterDelay] is clamped to zero. Under reduced motion the
/// text renders settled and taps do nothing. Screen readers hear the whole
/// [text] once, not per letter.
class SbBouncyText extends StatefulWidget {
  /// The text to bounce; split into grapheme clusters.
  final String text;

  /// Style applied to every letter; null uses the inherited style.
  final TextStyle? style;

  /// Delay between consecutive letters; defaults to 50 ms.
  final Duration letterDelay;

  /// Whether the sequence plays on load; defaults to true.
  final bool autoPlay;

  const SbBouncyText({
    super.key,
    required this.text,
    this.style,
    this.letterDelay = const Duration(milliseconds: 50),
    this.autoPlay = true,
  });

  @override
  State<SbBouncyText> createState() => _SbBouncyTextState();
}

class _SbBouncyTextState extends State<SbBouncyText>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late List<Animation<double>> _animations;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();

    // A negative stagger would make the per-letter intervals run backwards.
    // The clamp lives here rather than in an assert because comparing
    // Durations is not a constant expression, which made the `const`
    // constructor unusable in const contexts.
    final letterDelay = widget.letterDelay.isNegative
        ? Duration.zero
        : widget.letterDelay;

    // Total duration depends on number of letters and delay
    final totalDuration = Duration(
      milliseconds: 600 + (widget.text.length * letterDelay.inMilliseconds),
    );

    _controller = AnimationController(vsync: this, duration: totalDuration);

    _buildAnimations();

    if (widget.autoPlay) {
      _controller.forward();
    }
  }

  void _buildAnimations() {
    _animations = [];
    final characters = widget.text.characters.toList();
    final totalMs = _controller.duration!.inMilliseconds;
    final delayMs = widget.letterDelay.isNegative
        ? 0
        : widget.letterDelay.inMilliseconds;
    for (int i = 0; i < characters.length; i++) {
      final double startTime = totalMs <= 0 ? 0 : (i * delayMs) / totalMs;
      final double endTime = totalMs <= 0
          ? 1
          : (startTime + (600 / totalMs)).clamp(0.0, 1.0);
      _animations.add(
        TweenSequence<double>([
          TweenSequenceItem(
            tween: Tween<double>(
              begin: 0.0,
              end: -15.0,
            ).chain(CurveTween(curve: Curves.easeOutQuad)),
            weight: 30.0,
          ),
          TweenSequenceItem(
            tween: Tween<double>(
              begin: -15.0,
              end: 5.0,
            ).chain(CurveTween(curve: Curves.easeInQuad)),
            weight: 30.0,
          ),
          TweenSequenceItem(
            tween: Tween<double>(
              begin: 5.0,
              end: 0.0,
            ).chain(CurveTween(curve: Curves.elasticOut)),
            weight: 40.0,
          ),
        ]).animate(
          CurvedAnimation(
            parent: _controller,
            curve: Interval(startTime, endTime),
          ),
        ),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion == _reduceMotion) return;
    _reduceMotion = reduceMotion;
    if (_reduceMotion) {
      _controller
        ..stop()
        ..value = 1.0;
    } else if (widget.autoPlay) {
      _controller.forward(from: 0.0);
    }
  }

  @override
  void didUpdateWidget(covariant SbBouncyText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.text != oldWidget.text ||
        widget.letterDelay != oldWidget.letterDelay ||
        widget.autoPlay != oldWidget.autoPlay) {
      _controller.stop();
      _controller.duration = Duration(
        milliseconds:
            600 + (widget.text.length * widget.letterDelay.inMilliseconds),
      );
      _buildAnimations();
      if (widget.autoPlay && !_reduceMotion) _controller.forward(from: 0.0);
    }
  }

  void triggerAnimation() {
    if (_reduceMotion) return;
    _controller.forward(from: 0.0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final characters = widget.text.characters.toList();

    return Semantics(
      label: widget.text,
      excludeSemantics: true,
      onTap: triggerAnimation,
      child: GestureDetector(
        onTap: triggerAnimation,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(characters.length, (index) {
            final char = characters[index];
            // Handle spaces which don't need animation wrappers as heavily, but maintain spacing
            if (char == ' ') {
              return Text(' ', style: widget.style);
            }

            return AnimatedBuilder(
              animation: _animations[index],
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, _animations[index].value),
                  child: child,
                );
              },
              child: Text(char, style: widget.style),
            );
          }),
        ),
      ),
    );
  }
}
