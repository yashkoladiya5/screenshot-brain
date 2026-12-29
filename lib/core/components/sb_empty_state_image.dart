import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A centered empty-state placeholder: an illustration, a title, an optional
/// description and an optional action button.
///
/// The whole column is exposed to screen readers as a single live region
/// labelled "title. description" (or just the title when the description is
/// empty), the illustration itself is excluded from semantics, and a missing
/// asset falls back to an `image_not_supported` icon instead of throwing.
/// The content is wrapped in a scroll view so it degrades gracefully in
/// short viewports.
class SbEmptyStateImage extends StatelessWidget {
  /// Path of the illustration asset to load.
  final String imagePath;

  /// The headline shown under the illustration, announced as a header.
  final String title;

  /// Supporting copy shown under the title; omitted when empty.
  final String description;

  /// Optional widget (typically a button) shown below the text.
  final Widget? action;

  /// The illustration's height; defaults to `200`. Non-positive or non-finite
  /// values collapse the image to zero height.
  final double imageHeight;

  const SbEmptyStateImage({
    super.key,
    required this.imagePath,
    required this.title,
    required this.description,
    this.action,
    this.imageHeight = 200.0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final height = imageHeight.isFinite && imageHeight > 0 ? imageHeight : 0.0;

    return Semantics(
      container: true,
      liveRegion: true,
      label: description.isEmpty ? title : '$title. $description',
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(SBSpacing.xl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ExcludeSemantics(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      imagePath,
                      height: height,
                      fit: BoxFit.contain,
                      // The title and description already carry the meaning; without
                      // this the asset path/URL is announced as a meaningless image.
                      excludeFromSemantics: true,
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(
                          Icons.image_not_supported_rounded,
                          size: 100,
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.5,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: SBSpacing.xl),
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    if (description.isNotEmpty) ...[
                      const SizedBox(height: SBSpacing.sm),
                      Text(
                        description,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (action != null) ...[
                const SizedBox(height: SBSpacing.xl),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
