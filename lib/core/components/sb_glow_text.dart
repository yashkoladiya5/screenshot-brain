import 'package:flutter/material.dart';

class SbGlowText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final Color glowColor;
  final double blurRadius;
  final Offset offset;
  final TextAlign? textAlign;
  final TextOverflow? overflow;
  final int? maxLines;

  /// Optional screen-reader label; defaults to [text].
  final String? semanticLabel;

  const SbGlowText(
    this.text, {
    super.key,
    required this.glowColor,
    this.blurRadius = 8.0,
    this.offset = Offset.zero,
    this.style,
    this.textAlign,
    this.overflow,
    this.maxLines,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    // Create a shadow that acts as a glow
    final safeBlur = blurRadius.isFinite && blurRadius > 0 ? blurRadius : 0.0;
    final glowShadow = Shadow(
      color: glowColor,
      blurRadius: safeBlur,
      offset: offset,
    );

    // Merge the provided style with the glow shadow
    final effectiveStyle =
        style?.copyWith(
          shadows: [
            if (style?.shadows != null) ...style!.shadows!,
            glowShadow,
            // Add a second stronger shadow to intensify the glow core
            Shadow(
              color: glowColor.withValues(alpha: 0.5),
              blurRadius: safeBlur * 0.5,
              offset: offset,
            ),
          ],
        ) ??
        TextStyle(
          shadows: [
            glowShadow,
            Shadow(
              color: glowColor.withValues(alpha: 0.5),
              blurRadius: safeBlur * 0.5,
              offset: offset,
            ),
          ],
        );

    return Semantics(
      label: semanticLabel ?? text,
      excludeSemantics: true,
      child: Text(
        text,
        style: effectiveStyle,
        textAlign: textAlign,
        overflow: overflow,
        maxLines: maxLines,
      ),
    );
  }
}
