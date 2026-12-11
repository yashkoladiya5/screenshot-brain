import 'package:flutter/material.dart';

class SbShimmerText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final Color baseColor;
  final Color highlightColor;
  final Duration duration;

  /// Optional screen-reader label; the text is announced when omitted.
  final String? semanticLabel;

  const SbShimmerText({
    super.key,
    required this.text,
    this.style,
    this.baseColor = Colors.grey,
    this.highlightColor = Colors.white,
    this.duration = const Duration(milliseconds: 1500),
    this.semanticLabel,
  });

  @override
  State<SbShimmerText> createState() => _SbShimmerTextState();
}

class _SbShimmerTextState extends State<SbShimmerText>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _reduceMotion = false;

  static Duration _safeDuration(Duration value) =>
      value <= Duration.zero ? const Duration(milliseconds: 1) : value;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _safeDuration(widget.duration),
    );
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

  @override
  void didUpdateWidget(covariant SbShimmerText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _controller.duration = _safeDuration(widget.duration);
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
    final label = (widget.semanticLabel ?? widget.text).trim();
    final labelled = Semantics(
      label: label.isEmpty ? null : label,
      excludeSemantics: true,
      child: Text(widget.text, style: widget.style),
    );
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) {
            return LinearGradient(
              colors: [
                widget.baseColor,
                widget.highlightColor,
                widget.baseColor,
              ],
              stops: const [0.0, 0.5, 1.0],
              begin: Alignment(-1.0 + (_controller.value * 3), 0.0),
              end: Alignment(1.0 + (_controller.value * 3), 0.0),
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: labelled,
    );
  }
}
