import 'package:flutter/material.dart';
import 'dart:math' as math;

/// Glitching text: while [isGlitching] is true, [text] is drawn with a
/// chromatic-aberration split — a cyan copy shifted left and a red copy
/// shifted right by a random intensity — plus a random horizontal slice of
/// the main text displaced by up to 4 px, re-randomised every 150 ms.
///
/// With [isGlitching] false (or under reduced motion) the plain [style] text
/// is drawn instead. Screen readers hear [text] once, not the glitch
/// layers.
class SbCyberGlitchText extends StatefulWidget {
  /// The text to display and glitch.
  final String text;

  /// Style applied to the main text layers.
  final TextStyle style;

  /// Whether the glitch effect is active; defaults to true.
  final bool isGlitching;

  const SbCyberGlitchText({
    super.key,
    required this.text,
    required this.style,
    this.isGlitching = true,
  });

  @override
  State<SbCyberGlitchText> createState() => _SbCyberGlitchTextState();
}

class _SbCyberGlitchTextState extends State<SbCyberGlitchText>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;
  final math.Random _random = math.Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _controller
        ..stop()
        ..value = 0.0;
    } else if (widget.isGlitching && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(SbCyberGlitchText oldWidget) {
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
    return Semantics(
      label: widget.text,
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          if (!widget.isGlitching || _controller.value == 0) {
            return Text(widget.text, style: widget.style);
          }

          final double intensity =
              _random.nextDouble() * 4.0 * _controller.value;
          final double sliceY = _random.nextDouble() * 50;
          final double sliceHeight = _random.nextDouble() * 10 + 2;

          return Stack(
            alignment: Alignment.center,
            children: [
              // Cyan channel shifted left
              Transform.translate(
                offset: Offset(-intensity, 0),
                child: Text(
                  widget.text,
                  style: widget.style.copyWith(
                    color: Colors.cyanAccent.withValues(alpha: 0.8),
                  ),
                ),
              ),

              // Red channel shifted right
              Transform.translate(
                offset: Offset(intensity, 0),
                child: Text(
                  widget.text,
                  style: widget.style.copyWith(
                    color: Colors.redAccent.withValues(alpha: 0.8),
                  ),
                ),
              ),

              // The main text, with a random horizontal slice shifted
              ClipPath(
                clipper: _GlitchSliceClipper(
                  sliceY: sliceY,
                  sliceHeight: sliceHeight,
                ),
                child: Transform.translate(
                  offset: Offset(_random.nextDouble() * 8 - 4, 0),
                  child: Text(widget.text, style: widget.style),
                ),
              ),

              // The rest of the main text
              ClipPath(
                clipper: _GlitchInverseSliceClipper(
                  sliceY: sliceY,
                  sliceHeight: sliceHeight,
                ),
                child: Text(widget.text, style: widget.style),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _GlitchSliceClipper extends CustomClipper<Path> {
  final double sliceY;
  final double sliceHeight;

  _GlitchSliceClipper({required this.sliceY, required this.sliceHeight});

  @override
  Path getClip(Size size) {
    // The slice is generated in a fixed 0..50px window; on a short text it
    // can run past the box, which made the inverse path below negative.
    final top = sliceY.clamp(0.0, size.height);
    final height = sliceHeight.clamp(0.0, size.height - top);
    return Path()..addRect(Rect.fromLTWH(0, top, size.width, height));
  }

  @override
  bool shouldReclip(covariant _GlitchSliceClipper oldClipper) {
    return oldClipper.sliceY != sliceY || oldClipper.sliceHeight != sliceHeight;
  }
}

class _GlitchInverseSliceClipper extends CustomClipper<Path> {
  final double sliceY;
  final double sliceHeight;

  _GlitchInverseSliceClipper({required this.sliceY, required this.sliceHeight});

  @override
  Path getClip(Size size) {
    final top = sliceY.clamp(0.0, size.height);
    final height = sliceHeight.clamp(0.0, size.height - top);
    final bottom = top + height;
    return Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, top))
      ..addRect(Rect.fromLTWH(0, bottom, size.width, size.height - bottom));
  }

  @override
  bool shouldReclip(covariant _GlitchInverseSliceClipper oldClipper) {
    return oldClipper.sliceY != sliceY || oldClipper.sliceHeight != sliceHeight;
  }
}
