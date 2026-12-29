import 'package:flutter/material.dart';

/// Text with a shimmering highlight band that sweeps across it on a loop,
/// typically used as a loading placeholder for a label whose content is not
/// known yet.
///
/// The sweep is a [ShaderMask] over a moving linear gradient; under reduced
/// motion the controller parks at the midpoint so the text stays still but
/// still readable. A non-positive [duration] is bumped to 1 ms because
/// `repeat()` asserts on zero-length durations.
class SbShimmerText extends StatefulWidget {
  /// The text to render and shimmer.
  final String text;

  /// The text's style; the shimmer tints whatever the text paints.
  final TextStyle? style;

  /// The gradient's base color; defaults to `Colors.grey`.
  final Color baseColor;

  /// The moving highlight's color; defaults to `Colors.white`.
  final Color highlightColor;

  /// One sweep cycle's length; defaults to 1500 ms.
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
