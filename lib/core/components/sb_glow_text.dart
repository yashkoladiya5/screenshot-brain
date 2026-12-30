import 'package:flutter/material.dart';

/// Text with a neon glow: [text] renders in [style] (or the inherited
/// style) with two [glowColor] shadows — a wide halo at [blurRadius] and a
/// tighter 50%-alpha core at half the blur — appended to any shadows the
/// style already carries.
///
/// A non-finite or non-positive [blurRadius] renders as zero and a
/// non-finite [offset] falls back to zero. [textAlign], [overflow] and
/// [maxLines] pass through to the [Text]; screen readers hear [semanticLabel]
/// or the text itself, with a blank label announced as nothing.
class SbGlowText extends StatelessWidget {
  /// The text to display.
  final String text;

  /// Style of the glyphs; null uses the inherited style.
  final TextStyle? style;

  /// Color of both glow shadows.
  final Color glowColor;

  /// Blur radius of the wide halo; defaults to 8.
  final double blurRadius;

  /// Offset of the glow shadows; defaults to zero.
  final Offset offset;

  /// Horizontal alignment of the text when it wraps.
  final TextAlign? textAlign;

  /// How to clip overflowing text.
  final TextOverflow? overflow;

  /// Maximum number of lines to render.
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
    final safeOffset = offset.dx.isFinite && offset.dy.isFinite
        ? offset
        : Offset.zero;
    final label = (semanticLabel ?? text).trim();
    final glowShadow = Shadow(
      color: glowColor,
      blurRadius: safeBlur,
      offset: safeOffset,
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
              offset: safeOffset,
            ),
          ],
        ) ??
        TextStyle(
          shadows: [
            glowShadow,
            Shadow(
              color: glowColor.withValues(alpha: 0.5),
              blurRadius: safeBlur * 0.5,
              offset: safeOffset,
            ),
          ],
        );

    return Semantics(
      label: label.isEmpty ? null : label,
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
