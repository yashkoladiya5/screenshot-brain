import 'package:flutter/material.dart';

/// Text painted with a [gradient] through a [ShaderMask]: the shader is
/// created over the text's own bounds and applied with [blendMode] (default
/// [BlendMode.srcIn], which keeps the glyph shapes).
///
/// [style] falls back to the theme's headline medium when
/// [useHeadlineDefault] is true, so the gradient never washes out against
/// the body color. A [maxLines] of zero or less is treated as unlimited, and
/// [softWrap] passes through to the [Text]. Screen readers hear
/// [semanticLabel] (default the visible [text]); a blank label is silent and
/// the painted text is excluded from semantics.
class SbGradientText extends StatelessWidget {
  /// The text to paint with the gradient.
  final String text;

  /// Style of the glyphs; null falls back to headline medium when
  /// [useHeadlineDefault] is true, otherwise the inherited style.
  final TextStyle? style;

  /// Gradient used as the text's shader.
  final Gradient gradient;

  /// Horizontal alignment of the text.
  final TextAlign? textAlign;

  /// How to clip overflowing text.
  final TextOverflow? overflow;

  /// Maximum number of lines; zero or less means unlimited.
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
