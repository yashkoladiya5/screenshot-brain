import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbAvatar extends StatelessWidget {
  final String? imageUrl;
  final String? initials;
  final double radius;
  final Color? backgroundColor;
  final Color? foregroundColor;

  /// Optional online/status dot drawn at the bottom-right of the avatar.
  final Color? statusColor;

  /// Accessibility label; defaults to the initials.
  final String? semanticLabel;

  const SbAvatar({
    super.key,
    this.imageUrl,
    this.initials,
    this.radius = SBRadius.xl,
    this.backgroundColor,
    this.foregroundColor,
    this.statusColor,
    this.semanticLabel,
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

    final Widget circle;
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      circle = CircleAvatar(
        radius: radius,
        backgroundColor: bg,
        backgroundImage: NetworkImage(imageUrl!),
        onBackgroundImageError: (_, _) {},
        child: null,
      );
    } else {
      circle = CircleAvatar(
        radius: radius,
        backgroundColor: bg,
        foregroundColor: fg,
        child: Text(
          (initials ?? '')
              .trim()
              .substring(0, (initials ?? '').trim().length.clamp(0, 2))
              .toUpperCase(),
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: radius * 0.8),
        ),
      );
    }

    final labelled = Semantics(
      label: semanticLabel ?? initials,
      image: true,
      child: circle,
    );

    final status = statusColor;
    if (status == null) return labelled;

    final dotSize = (radius * 0.55).clamp(8.0, 16.0);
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
