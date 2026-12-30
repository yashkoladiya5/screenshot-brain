import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'dart:async';

/// Glitching text that periodically bursts: every [glitchInterval] it runs
/// a 400 ms glitch during which the base text dims to 20% opacity while
/// cyan, pink and yellow slices of the [text] (with glow shadows) and a
/// flashing white ghost jump sideways by up to ±3 px, re-randomised each
/// frame.
///
/// [glitchInterval] values under 250 ms are raised to 250 ms so the timer
/// cannot pin the isolate. With [isAnimated] false — or under reduced
/// motion — the text stays still with no bursts. [style] defaults to bold
/// headline medium in on-surface. Screen readers hear [text] once.
class SbGlitchText extends StatefulWidget {
  /// The text to render and glitch.
  final String text;

  /// Style of the glyphs; null uses bold headline medium on-surface.
  final TextStyle? style;

  /// Whether bursts run on the timer; defaults to true.
  final bool isAnimated;

  /// Delay between glitch bursts; defaults to 3 seconds and is floored at
  /// 250 ms.
  final Duration glitchInterval;

  const SbGlitchText({
    super.key,
    required this.text,
    this.style,
    this.isAnimated = true,
    this.glitchInterval = const Duration(milliseconds: 3000),
  });

  @override
  State<SbGlitchText> createState() => _SbGlitchTextState();
}

class _SbGlitchTextState extends State<SbGlitchText>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  Timer? _glitchTimer;
  bool _reduceMotion = false;
  final math.Random _random = math.Random();

  bool _isGlitching = false;
  double _offset1 = 0;
  double _offset2 = 0;
  double _offset3 = 0;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 400),
        )..addListener(() {
          if (_isGlitching) {
            setState(() {
              // Rapidly randomize offsets during the glitch burst
              _offset1 = (_random.nextDouble() - 0.5) * 6;
              _offset2 = (_random.nextDouble() - 0.5) * 6;
              _offset3 = (_random.nextDouble() - 0.5) * 6;
            });
          }
        });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      // A still, un-offset glyph is the whole point of reduced motion here;
      // the periodic burst would otherwise keep re-triggering the controller.
      _glitchTimer?.cancel();
      _controller.stop();
      // The mutations must be announced: the build reads _isGlitching and the
      // offsets, and without setState the stale glitch offsets stayed painted
      // until an unrelated rebuild happened.
      setState(() {
        _isGlitching = false;
        _offset1 = _offset2 = _offset3 = 0;
      });
    } else if (widget.isAnimated && _glitchTimer == null) {
      _startGlitchCycle();
    }
  }

  @override
  void didUpdateWidget(SbGlitchText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.glitchInterval != oldWidget.glitchInterval) {
      if (widget.isAnimated && !_reduceMotion) {
        _startGlitchCycle();
      } else {
        _glitchTimer?.cancel();
        _glitchTimer = null;
      }
    }
    if (widget.isAnimated != oldWidget.isAnimated) {
      if (widget.isAnimated && !_reduceMotion) {
        _startGlitchCycle();
      } else {
        _glitchTimer?.cancel();
        _controller.stop();
        setState(() {
          _isGlitching = false;
          _offset1 = _offset2 = _offset3 = 0;
        });
      }
    }
  }

  void _startGlitchCycle() {
    if (_reduceMotion) return;
    _glitchTimer?.cancel();
    // A zero/negative interval would fire the timer continuously and peg the
    // main isolate; keep a sane minimum between bursts.
    final interval = widget.glitchInterval < const Duration(milliseconds: 250)
        ? const Duration(milliseconds: 250)
        : widget.glitchInterval;
    _glitchTimer = Timer.periodic(interval, (timer) {
      if (!mounted || _reduceMotion) return;
      // Trigger a short burst of glitching
      _isGlitching = true;
      // whenCompleteOrCancel, not then: didChangeDependencies/didUpdateWidget
      // stop the controller when motion is reduced or animation is toggled
      // off, and a canceled TickerFuture never completes — the burst state
      // and glyph offsets would stay stuck on forever.
      _controller.forward(from: 0.0).whenCompleteOrCancel(() {
        if (!mounted) return;
        _isGlitching = false;
        setState(() {
          _offset1 = _offset2 = _offset3 = 0;
        });
      });
    });
  }

  @override
  void dispose() {
    _glitchTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final baseStyle =
        widget.style ??
        theme.textTheme.headlineMedium?.copyWith(
          color: theme.colorScheme.onSurface,
          fontWeight: FontWeight.bold,
        ) ??
        const TextStyle();

    // Determine slice heights for the clipping effect
    final double slice1Height = _isGlitching
        ? 0.3 + _random.nextDouble() * 0.2
        : 0.33;
    final double slice2Height = _isGlitching
        ? 0.2 + _random.nextDouble() * 0.3
        : 0.33;

    return Semantics(
      label: widget.text,
      excludeSemantics: true,
      child: Stack(
        children: [
          // 1. Base layer (unaffected)
          Opacity(
            opacity: _isGlitching ? 0.2 : 1.0,
            child: Text(widget.text, style: baseStyle),
          ),

          // 2. Cyan Shift Layer (Top Slice)
          if (_isGlitching)
            Transform.translate(
              offset: Offset(_offset1, 0),
              child: ClipRect(
                child: Align(
                  alignment: Alignment.topCenter,
                  heightFactor: slice1Height,
                  child: Text(
                    widget.text,
                    style: baseStyle.copyWith(
                      color: Colors.cyanAccent,
                      shadows: [
                        const Shadow(color: Colors.cyanAccent, blurRadius: 4),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // 3. Magenta Shift Layer (Middle Slice)
          if (_isGlitching)
            Transform.translate(
              offset: Offset(_offset2, 0),
              child: ClipRect(
                child: Align(
                  alignment: Alignment.center,
                  heightFactor: slice2Height,
                  child: Text(
                    widget.text,
                    style: baseStyle.copyWith(
                      color: Colors.pinkAccent,
                      shadows: [
                        const Shadow(color: Colors.pinkAccent, blurRadius: 4),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // 4. Yellow Shift Layer (Bottom Slice)
          if (_isGlitching)
            Transform.translate(
              offset: Offset(_offset3, 0),
              child: ClipRect(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  heightFactor: 1.0 - slice1Height - slice2Height,
                  child: Text(
                    widget.text,
                    style: baseStyle.copyWith(color: Colors.yellowAccent),
                  ),
                ),
              ),
            ),

          // 5. White overlay text during glitch to simulate flash
          if (_isGlitching)
            Transform.translate(
              offset: Offset(_offset1 * 0.5, _offset2 * 0.5),
              child: Opacity(
                opacity: _random.nextDouble() > 0.5 ? 0.8 : 0.2,
                child: Text(
                  widget.text,
                  style: baseStyle.copyWith(color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
