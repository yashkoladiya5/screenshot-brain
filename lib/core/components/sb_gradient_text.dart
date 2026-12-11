import 'package:flutter/material.dart';

class SbGradientText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final Gradient gradient;
  final TextAlign? textAlign;
  final TextOverflow? overflow;
  final int? maxLines;

  /// Defaults the base style to the headline large when none is given, so the
  /// widget never falls back to the body colour and washes out the gradient.
  final bool useHeadlineDefault;

  /// Optional screen-reader text when the painted [text] is decorative or
  /// abbreviated; defaults to the visible text.
  final String? semanticLabel;

  /// Whether the text should soft-wrap when it exceeds [maxLines].
  final bool softWrap;

  /// Optional blend mode; `srcIn` keeps the glyph shapes (the default).
  final BlendMode blendMode;

  const SbGradientText(
    this.text, {
    super.key,
    required this.gradient,
    this.style,
    this.textAlign,
    this.overflow,
    this.maxLines,
    this.useHeadlineDefault = true,
    this.semanticLabel,
    this.softWrap = true,
    this.blendMode = BlendMode.srcIn,
  });

  @override
  Widget build(BuildContext context) {
    final label = (semanticLabel ?? text).trim();
    final lines = maxLines == null || maxLines! > 0 ? maxLines : null;
    return Semantics(
      label: label.isEmpty ? null : label,
      // The painted Text would otherwise be announced after the label.
      excludeSemantics: true,
      child: ShaderMask(
        blendMode: blendMode,
        shaderCallback: (bounds) {
          return gradient.createShader(
            Rect.fromLTWH(0, 0, bounds.width, bounds.height),
          );
        },
        child: Text(
          text,
          style:
              style ??
              (useHeadlineDefault
                  ? Theme.of(context).textTheme.headlineMedium
                  : null),
          textAlign: textAlign,
          overflow: overflow,
          maxLines: lines,
          softWrap: softWrap,
        ),
      ),
    );
  }
}
