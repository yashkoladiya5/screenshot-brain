import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbImageView extends StatelessWidget {
  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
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
