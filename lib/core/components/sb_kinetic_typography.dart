import 'package:flutter/material.dart';
import 'dart:math' as math;

/// Kinetic typography: each character of [text] rides a sine wave,
/// oscillating vertically by up to [waveAmplitude] pixels while the phase
/// sweeps across the string by [waveFrequency] per character, looping every
/// [animationDuration].
///
/// Spaces render as static text so they never animate. A negative
/// [animationDuration] is clamped to 1 ms because the controller asserts.
/// Under reduced motion the wave freezes at its mid-cycle shape. [style]
/// defaults to bold display small; the text is announced character by
/// character as a Row.
class SbKineticTypography extends StatefulWidget {
  /// The text to wave; split per character (spaces stay still).
  final String text;

  /// Style applied to every character; null uses bold display small.
  final TextStyle? style;

  /// Peak vertical displacement in pixels; defaults to 15.
  final double waveAmplitude;

  /// Phase added per character, controlling wave tightness; defaults to
  /// 0.5 radians.
  final double waveFrequency;

  /// Length of one full wave cycle; defaults to 2 seconds.
  final Duration animationDuration;

  const SbKineticTypography({
    super.key,
    required this.text,
    this.style,
    this.waveAmplitude = 15.0,
    this.waveFrequency = 0.5,
    this.animationDuration = const Duration(seconds: 2),
  });

  @override
  State<SbKineticTypography> createState() => _SbKineticTypographyState();
}

class _SbKineticTypographyState extends State<SbKineticTypography> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      // AnimationController asserts on a negative duration; clamp it.
      duration: widget.animationDuration.isNegative
          ? const Duration(milliseconds: 1)
          : widget.animationDuration,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _controller
        ..stop()
        ..value = 0.5;
    } else if (!_controller.isAnimating) {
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
    final theme = Theme.of(context);
    final textStyle = widget.style ?? theme.textTheme.displaySmall?.copyWith(
      fontWeight: FontWeight.bold,
    ) ?? const TextStyle(fontSize: 32);

    final List<String> characters = widget.text.split('');

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(characters.length, (index) {
        final char = characters[index];
        
        // Handle spaces without animation wrappers for better performance
        if (char == ' ') {
          return Text(' ', style: textStyle);
        }

        return AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            // Calculate a wave phase based on both the character's index and time
            // index * frequency controls how "tight" the wave is across the string
            // _controller.value * 2pi controls the movement through time
            final double phase = (index * widget.waveFrequency) + (_controller.value * 2 * math.pi);
            
            // Calculate the vertical offset using sine wave
            final double offsetY = math.sin(phase) * widget.waveAmplitude;

            return Transform.translate(
              offset: Offset(0, offsetY),
              child: child,
            );
          },
          child: Text(char, style: textStyle),
        );
      }),
    );
  }
}
