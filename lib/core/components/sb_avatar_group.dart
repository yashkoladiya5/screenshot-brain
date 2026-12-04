import 'package:flutter/material.dart';
// Assuming this exists or falls back to basic

class SbAvatarGroup extends StatelessWidget {
  final List<String> imageUrls;
  final int maxAvatars;
  final double size;

  /// Accessibility label for the whole cluster (e.g. "3 shared with").
  final String? semanticLabel;

  const SbAvatarGroup({
    super.key,
    required this.imageUrls,
    this.maxAvatars = 4,
    this.size = 40.0,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (imageUrls.isEmpty) return const SizedBox.shrink();
    final limit = maxAvatars <= 0 ? 1 : maxAvatars;
    final displayUrls = imageUrls.take(limit).toList();
    final remainingCount = imageUrls.length - limit;

    return Semantics(
      label:
          semanticLabel ??
          (remainingCount > 0
              ? '${imageUrls.length} people, $remainingCount more'
              : '${imageUrls.length} people'),
      child: SizedBox(
        height: size,
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            for (int i = 0; i < displayUrls.length; i++)
              Positioned(
                left: i * (size * 0.7), // Overlap effect
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: colorScheme.surface, width: 2),
                  ),
                  child: CircleAvatar(
                    radius: (size - 4) / 2, // Account for border
                    backgroundImage: NetworkImage(displayUrls[i]),
                    onBackgroundImageError: (_, _) {},
                    backgroundColor: colorScheme.surfaceContainerHighest,
                  ),
                ),
              ),
            if (remainingCount > 0)
              Positioned(
                left: displayUrls.length * (size * 0.7),
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    color: colorScheme.secondaryContainer,
                    shape: BoxShape.circle,
                    border: Border.all(color: colorScheme.surface, width: 2),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '+$remainingCount',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSecondaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
