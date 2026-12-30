import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A circular avatar showing an [imageUrl] (via [NetworkImage]) or, when no
/// image is given, up to two grapheme clusters of [initials] uppercased —
/// empty initials fall back to '?'.
///
/// [statusColor] paints an online dot at the bottom-right, optionally
/// described to screen readers by [statusSemanticLabel]. [onTap] makes the
/// avatar an announced button. Colors default to the theme's primary
/// container; a non-finite [radius] renders as zero. Requires either
/// [imageUrl] or [initials].
class SbAvatar extends StatelessWidget {
  /// URL of the avatar image; takes precedence over [initials] when set.
  final String? imageUrl;

  /// Fallback text shown when [imageUrl] is null or empty.
  final String? initials;

  /// Radius of the circle; defaults to [SBRadius.xl].
  final double radius;

  /// Background color; defaults to the theme's primary container.
  final Color? backgroundColor;

  /// Color of the initials text; defaults to on-primary-container.
  final Color? foregroundColor;

  /// Optional online/status dot drawn at the bottom-right of the avatar.
  final Color? statusColor;

  /// Accessibility label; defaults to the initials.
  final String? semanticLabel;

  /// Optional spoken description of [statusColor], e.g. 'online'. Without it
  /// the status dot is purely visual.
  final String? statusSemanticLabel;

  /// Optional tap handler; makes the avatar an announced button.
  final VoidCallback? onTap;

  const SbAvatar({
    super.key,
    this.imageUrl,
    this.initials,
    this.radius = SBRadius.xl,
    this.backgroundColor,
    this.foregroundColor,
    this.statusColor,
    this.semanticLabel,
    this.statusSemanticLabel,
    this.onTap,
  }) : assert(
         imageUrl != null || initials != null,
         'Either imageUrl or initials must be provided',
       );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final bg = backgroundColor ?? colorScheme.primaryContainer;
    final fg = foregroundColor ?? colorScheme.onPrimaryContainer;
    // CircleAvatar asserts on a negative radius; clamp geometry from
    // responsive callers before building either variant.
    final avatarRadius = radius.isFinite && radius > 0 ? radius : 0.0;

    final Widget circle;
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      circle = CircleAvatar(
        radius: avatarRadius,
        backgroundColor: bg,
        backgroundImage: NetworkImage(imageUrl!),
        onBackgroundImageError: (_, _) {},
        child: null,
      );
    } else {
      // Take whole grapheme clusters instead of UTF-16 units: substring(0, 2)
      // could cut an emoji/flag in half and render mojibake. Empty initials
      // fall back to a placeholder rather than an invisible circle.
      final rawInitials = (initials ?? '').trim();
      final label = rawInitials.isEmpty
          ? '?'
          : rawInitials.characters.take(2).toString().toUpperCase();
      circle = CircleAvatar(
        radius: avatarRadius,
        backgroundColor: bg,
        foregroundColor: fg,
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: avatarRadius * 0.8,
          ),
        ),
      );
    }

    final baseLabel = semanticLabel ?? initials;
    // Only describe the dot when it is actually painted: a status label with
    // no status colour used to announce a state the avatar did not show.
    final statusLabel = statusColor == null ? null : statusSemanticLabel;
    final tappable = onTap == null
        ? circle
        : GestureDetector(onTap: onTap, child: circle);
    final labelled = Semantics(
      label: statusLabel == null || statusLabel.isEmpty
          ? baseLabel
          : '${baseLabel ?? 'Avatar'}, $statusLabel',
      image: true,
      button: onTap != null,
      excludeSemantics: true,
      child: tappable,
    );

    final status = statusColor;
    if (status == null) return labelled;

    final dotSize = (avatarRadius * 0.55).clamp(8.0, 16.0);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        labelled,
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: dotSize,
            height: dotSize,
            decoration: BoxDecoration(
              color: status,
              shape: BoxShape.circle,
              border: Border.all(color: colorScheme.surface, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}
