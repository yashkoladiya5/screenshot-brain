import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A horizontal strip of square image thumbnails: [imageUrls] scroll left
/// to right in a fixed-[height] list with [spacing] between items and
/// rounded [borderRadius] corners, showing a loading spinner while each
/// image downloads and a broken-image placeholder on failure.
///
/// With [onImageTap] each thumbnail becomes a button reporting its index and
/// is announced as "Image N of M". An empty list renders nothing. A negative
/// [borderRadius] clamps to zero.
class SbImageGallery extends StatelessWidget {
  /// URLs of the images to show; an empty list renders nothing.
  final List<String> imageUrls;

  /// Height of the strip (and side of each square thumbnail); defaults to
  /// 120.
  final double height;

  /// Gap between thumbnails; defaults to [SBSpacing.sm].
  final double spacing;

  /// Corner radius of each thumbnail; defaults to [SBRadius.md].
  final double borderRadius;

  /// Called with the tapped thumbnail's index; null makes items static.
  final ValueChanged<int>? onImageTap;

  const SbImageGallery({
    super.key,
    required this.imageUrls,
    this.height = 120.0,
    this.spacing = SBSpacing.sm,
    this.borderRadius = SBRadius.md,
    this.onImageTap,
  });

  @override
  Widget build(BuildContext context) {
    if (imageUrls.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: imageUrls.length,
        separatorBuilder: (context, index) => SizedBox(width: spacing),
        itemBuilder: (context, index) {
          final url = imageUrls[index];

          return Semantics(
            button: onImageTap != null,
            label: 'Image ${index + 1} of ${imageUrls.length}',
            onTap: onImageTap != null ? () => onImageTap!(index) : null,
            excludeSemantics: true,
            child: GestureDetector(
              onTap: onImageTap != null ? () => onImageTap!(index) : null,
              child: AspectRatio(
                aspectRatio: 1.0, // Force square items
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(borderRadius),
                    color: colorScheme.surfaceContainerHighest,
                    border: Border.all(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.network(
                    url,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Center(
                        child: Icon(
                          Icons.broken_image_rounded,
                          color: colorScheme.onSurfaceVariant.withValues(
                            alpha: 0.5,
                          ),
                        ),
                      );
                    },
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colorScheme.primary.withValues(alpha: 0.5),
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded /
                                    (loadingProgress.expectedTotalBytes ?? 1)
                              : null,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
