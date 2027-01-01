import 'package:flutter/material.dart';

/// Spotlight text: [text] is dimmed to its [style] color until a pointer
/// hovers it, when a circular [spotlightColor] radial glow (fading to
/// transparent by twice [spotlightRadius] in width-fraction terms) follows
/// the cursor through a ShaderMask, lighting the glyphs near it.
///
/// Hover tracking is skipped under reduced motion, leaving the plain text.
/// A non-finite or non-positive [spotlightRadius] renders as zero (the glow
/// vanishes); a zero-width layout is guarded against NaN gradients. The
/// text is announced with [semanticLabel] or the visible [text], with the
/// visual layers excluded.
class SbSpotlightText extends StatefulWidget {
  /// The text to render and illuminate.
  final String text;

  /// Style of the text; its color is the un-hovered tone (white glyphs are
  /// masked to it when not hovering).
  final TextStyle style;

  /// Color of the spotlight glow; defaults to white.
  final Color spotlightColor;

  /// Radius of the glow in logical pixels; defaults to 60.
  final double spotlightRadius;

  /// Optional screen-reader label; defaults to [text].
  final String? semanticLabel;

  const SbSpotlightText({
    super.key,
    required this.text,
    required this.style,
    this.spotlightColor = Colors.white,
    this.spotlightRadius = 60.0,
    this.semanticLabel,
  });

  @override
  State<SbSpotlightText> createState() => _SbSpotlightTextState();
}

class _SbSpotlightTextState extends State<SbSpotlightText> {
  Offset _mousePosition = Offset.zero;
  bool _isHovering = false;
  bool _reduceMotion = false;

  void _onHover(PointerEvent event) {
    if (!mounted || _reduceMotion) return;

    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final localPosition = renderBox.globalToLocal(event.position);

    setState(() {
      _mousePosition = localPosition;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final radius = widget.spotlightRadius.isFinite && widget.spotlightRadius > 0
        ? widget.spotlightRadius
        : 0.0;
    return Semantics(
      label: widget.semanticLabel ?? widget.text,
      excludeSemantics: true,
      child: MouseRegion(
        onEnter: (_) {
          if (!_reduceMotion) setState(() => _isHovering = true);
        },
        onHover: _onHover,
        onExit: (_) => setState(() => _isHovering = false),
        child: ShaderMask(
          shaderCallback: (Rect bounds) {
            if (!_isHovering) {
              // When not hovering, show the text normally or slightly dimmed
              // We can just return a solid color shader
              return LinearGradient(
                colors: [
                  widget.style.color ?? Colors.black,
                  widget.style.color ?? Colors.black,
                ],
              ).createShader(bounds);
            }

            // Create a radial gradient that acts as a spotlight
            // A zero-width or zero-height mask still gets this callback, and the
            // raw divides produced a NaN FractionalOffset and a NaN radius,
            // which the gradient rejects while resolving it.
            final double spanX = bounds.width <= 0 ? 1.0 : bounds.width;
            final double spanY = bounds.height <= 0 ? 1.0 : bounds.height;
            return RadialGradient(
              center: FractionalOffset(
                _mousePosition.dx / spanX,
                _mousePosition.dy / spanY,
              ),
              radius: radius / spanX * 2, // Scale radius relative to width
              colors: [
                widget.spotlightColor,
                widget.spotlightColor.withValues(alpha: 0.2),
                Colors.transparent,
              ],
              stops: const [0.0, 0.5, 1.0],
            ).createShader(bounds);
          },
          blendMode: _isHovering ? BlendMode.srcIn : BlendMode.srcIn,
          child: Text(
            widget.text,
            style: widget.style.copyWith(
              // The actual color is determined by the ShaderMask, but we set it white here as a base
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
