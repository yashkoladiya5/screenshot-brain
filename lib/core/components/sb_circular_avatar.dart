import 'package:flutter/material.dart';

/// A circular avatar: an [imageUrl] (via [NetworkImage]) when given,
/// otherwise up to two initials derived from [name] (first letters of the
/// first two words, grapheme-safe; '?' when blank), falling back to a person
/// icon when no name is set either.
///
/// [statusColor] paints a status dot at the lower-right edge, optionally
/// described to screen readers by [statusSemanticLabel]. [onTap] makes the
/// avatar an announced button; the label defaults to [name] or "Avatar".
/// Colors default to the theme's primary container, and a non-finite
/// [size] renders as zero.
class SbCircularAvatar extends StatelessWidget {
  /// URL of the avatar image; takes precedence over [name] when set.
  final String? imageUrl;

  /// Name used to derive the initials fallback.
  final String? name;

  /// Diameter of the avatar; defaults to 40.
  final double size;

  /// Background color of the initials fallback; defaults to the theme's
  /// primary container.
  final Color? backgroundColor;

  /// Color of the initials and placeholder icon; defaults to
  /// on-primary-container.
  final Color? foregroundColor;

  /// Optional status dot colour drawn at the lower-right edge.
  final Color? statusColor;

  /// Accessibility label; defaults to [name].
  final String? semanticLabel;

  /// Optional spoken description of [statusColor], e.g. 'online'.
  final String? statusSemanticLabel;

  /// Optional tap handler; makes the avatar an announced button.
  final VoidCallback? onTap;

  const SbCircularAvatar({
    super.key,
    this.imageUrl,
    this.name,
    this.size = 40.0,
    this.backgroundColor,
    this.foregroundColor,
    this.statusColor,
    this.semanticLabel,
    this.statusSemanticLabel,
    this.onTap,
  });

  String _getInitials(String name) {
    final cleaned = name.trim();
    if (cleaned.isEmpty) return '?';
    final parts = cleaned.split(RegExp(r'\s+'));
    String firstLetter(String part) =>
        part.characters.take(1).toString().toUpperCase();
    if (parts.length == 1) return firstLetter(parts[0]);
    // Grapheme clusters, not UTF-16 units: substring(0, 1) split emoji and
    // Indic conjuncts in half and rendered replacement characters.
    return '${firstLetter(parts[0])}${firstLetter(parts[1])}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final bg = backgroundColor ?? colorScheme.primaryContainer;
    final fg = foregroundColor ?? colorScheme.onPrimaryContainer;
    // CircleAvatar/Container assert on negative or NaN dimensions.
    final avatarSize = size.isFinite && size > 0 ? size : 0.0;

    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return _withStatus(
        context,
        CircleAvatar(
          radius: avatarSize / 2,
          backgroundImage: NetworkImage(imageUrl!),
          backgroundColor: colorScheme.surfaceContainerHighest,
          onBackgroundImageError: (_, _) {
            // If image fails, it falls back to background color naturally
          },
        ),
      );
    }

    return _withStatus(
      context,
      Container(
        width: avatarSize,
        height: avatarSize,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: name != null && name!.isNotEmpty
            ? Text(
                _getInitials(name!),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.bold,
                  fontSize: avatarSize * 0.35,
                ),
              )
            : Icon(Icons.person_rounded, color: fg, size: avatarSize * 0.6),
      ),
    );
  }

  Widget _withStatus(BuildContext context, Widget avatar) {
    final status = statusColor;
    final baseLabel = semanticLabel ?? name ?? 'Avatar';
    // Only describe a dot that is actually drawn.
    final statusLabel = status == null ? null : statusSemanticLabel;
    final tappable = onTap == null
        ? avatar
        : GestureDetector(onTap: onTap, child: avatar);
    final labelled = Semantics(
      label: statusLabel == null || statusLabel.isEmpty
          ? baseLabel
          : '$baseLabel, $statusLabel',
      image: true,
      button: onTap != null,
      excludeSemantics: true,
      child: tappable,
    );
    if (status == null) return labelled;
    final dotBase = size.isFinite && size > 0 ? size : 0.0;
    final dot = (dotBase * 0.28).clamp(8.0, 16.0);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        labelled,
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: dot,
            height: dot,
            decoration: BoxDecoration(
              color: status,
              shape: BoxShape.circle,
              border: Border.all(
                color: Theme.of(context).colorScheme.surface,
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
