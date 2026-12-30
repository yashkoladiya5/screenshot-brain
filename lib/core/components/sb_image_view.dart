import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A network image with built-in loading and error states: [url] is
/// rendered with [fit] (default cover) and clipped to [borderRadius]
/// (negative values clamp to zero).
///
/// While loading it shows a spinner on the surface container (determinate
/// when the total byte count is known), and a failed load falls back to a
/// broken-image icon. Announced to screen readers as an image labelled
/// [semanticLabel] (default "Image").
class SbImageView extends StatelessWidget {
  /// URL of the image to load.
  final String url;

  /// Width of the image box; unconstrained when null.
  final double? width;

  /// Height of the image box; unconstrained when null.
  final double? height;

  /// How the image fills its box; defaults to [BoxFit.cover].
  final BoxFit fit;

  /// Corner radius of the clip; defaults to [SBRadius.md].
  final double borderRadius;

  /// Optional screen-reader label; defaults to `Image`.
  final String? semanticLabel;

  const SbImageView({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius = SBRadius.md,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final radius = borderRadius < 0 ? 0.0 : borderRadius;

    return Semantics(
      image: true,
      label: semanticLabel ?? 'Image',
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.network(
          url,
          width: width,
          height: height,
          fit: fit,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Container(
              width: width,
              height: height,
              color: colorScheme.surfaceContainerHighest,
              child: Center(
                child: CircularProgressIndicator(
                  value:
                      loadingProgress.expectedTotalBytes != null &&
                          loadingProgress.expectedTotalBytes! > 0
                      ? (loadingProgress.cumulativeBytesLoaded /
                                loadingProgress.expectedTotalBytes!)
                            .clamp(0.0, 1.0)
                      : null,
                  strokeWidth: 2,
                ),
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) {
            return Container(
              width: width,
              height: height,
              color: colorScheme.surfaceContainerHighest,
              child: Icon(
                Icons.broken_image_rounded,
                color: colorScheme.onSurfaceVariant,
                size: SBSizes.iconLg,
              ),
            );
          },
        ),
      ),
    );
  }
}
