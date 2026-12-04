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

  const SbGradientText(
    this.text, {
    super.key,
    required this.gradient,
    this.style,
    this.textAlign,
    this.overflow,
    this.maxLines,
    this.useHeadlineDefault = true,
  });

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.srcIn,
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
        maxLines: maxLines,
      ),
    );
  }
}
