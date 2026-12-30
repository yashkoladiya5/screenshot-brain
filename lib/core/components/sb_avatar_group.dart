import 'package:flutter/material.dart';

/// A row of overlapping circular avatars built from [imageUrls], capped at
/// [maxAvatars] with a "+N" bubble for the rest.
///
/// Each avatar is a tappable button (when [onAvatarTapped] is set) reporting
/// its URL, and the cluster is announced with its total count ("N people, M
/// more", or [semanticLabel]). An empty list renders nothing; a non-finite
/// [size] collapses the cluster.
class SbAvatarGroup extends StatelessWidget {
  /// Avatar image URLs, shown left to right.
  final List<String> imageUrls;

  /// Maximum avatars shown before the "+N" bubble; defaults to 4 and is
  /// treated as 1 when non-positive.
  final int maxAvatars;

  /// Diameter of each avatar; defaults to 40.
  final double size;

  /// Accessibility label for the whole cluster (e.g. "3 shared with").
  final String? semanticLabel;

  /// Optional tap handler receiving the tapped avatar URL.
  final ValueChanged<String>? onAvatarTapped;

  const SbAvatarGroup({
    super.key,
    required this.imageUrls,
    this.maxAvatars = 4,
    this.size = 40.0,
    this.semanticLabel,
    this.onAvatarTapped,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (imageUrls.isEmpty) return const SizedBox.shrink();
    // A negative/NaN size asserts inside SizedBox and produces a NaN stack
    // width, blanking the whole cluster.
    final avatarSize = size.isFinite && size > 0 ? size : 0.0;
    final limit = maxAvatars <= 0 ? 1 : maxAvatars;
    final displayUrls = imageUrls.take(limit).toList();
    final remainingCount = imageUrls.length > limit
        ? imageUrls.length - limit
        : 0;
    // Stack sizes itself to its constraints, not to the positioned children;
    // an unbounded parent therefore collapsed the cluster to zero width. Give
    // it the exact width of the overlapped row.
    final visibleCount = displayUrls.length + (remainingCount > 0 ? 1 : 0);
    final width = avatarSize + (visibleCount - 1) * avatarSize * 0.7;

    return Semantics(
      label:
          semanticLabel ??
          (remainingCount > 0
              ? '${imageUrls.length} people, $remainingCount more'
              : '${imageUrls.length} people'),
      child: SizedBox(
        width: width,
        height: avatarSize,
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            for (int i = 0; i < displayUrls.length; i++)
              Positioned(
                left: i * (avatarSize * 0.7), // Overlap effect
                child: Semantics(
                  button: onAvatarTapped != null,
                  label: 'Avatar ${i + 1}',
                  child: GestureDetector(
                    onTap: onAvatarTapped == null
                        ? null
                        : () => onAvatarTapped!(displayUrls[i]),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: colorScheme.surface,
                          width: 2,
                        ),
                      ),
                      child: CircleAvatar(
                        radius: avatarSize > 4 ? (avatarSize - 4) / 2 : 0.0,
                        backgroundImage: NetworkImage(displayUrls[i]),
                        onBackgroundImageError: (_, _) {},
                        backgroundColor: colorScheme.surfaceContainerHighest,
                      ),
                    ),
                  ),
                ),
              ),
            if (remainingCount > 0)
              Positioned(
                left: displayUrls.length * (avatarSize * 0.7),
                child: Container(
                  width: avatarSize,
                  height: avatarSize,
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
