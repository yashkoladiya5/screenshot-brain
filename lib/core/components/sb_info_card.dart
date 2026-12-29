import 'package:flutter/material.dart';
import '../design/tokens.dart';
import '../theme/theme_extensions.dart';

/// Callout kinds for [SbInfoCard].
enum SbInfoCardType {
  /// Neutral guidance; primary colors.
  info,

  /// Caution; warning colors.
  warning,

  /// Confirmation; success colors.
  success,
}

/// An inline callout card: a type-colored icon beside a bold title and a
/// description on a tinted, bordered surface.
///
/// The whole card is announced to screen readers as one label
/// "title. description" (description omitted when blank) with the painted
/// icon and text excluded, so nothing is announced twice. The icon and
/// palette follow [type] unless [iconOverride] replaces the glyph.
class SbInfoCard extends StatelessWidget {
  /// The callout's headline.
  final String title;

  /// The callout's supporting copy.
  final String description;

  /// The callout's kind, which picks the icon and color palette; defaults
  /// to [SbInfoCardType.info].
  final SbInfoCardType type;

  /// Optional icon replacing the type's default glyph.
  final IconData? iconOverride;

  const SbInfoCard({
    super.key,
    required this.title,
    required this.description,
    this.type = SbInfoCardType.info,
    this.iconOverride,
  });

  IconData get _icon {
    if (iconOverride != null) return iconOverride!;
    switch (type) {
      case SbInfoCardType.info:
        return Icons.info_outline_rounded;
      case SbInfoCardType.warning:
        return Icons.warning_amber_rounded;
      case SbInfoCardType.success:
        return Icons.check_circle_outline_rounded;
    }
  }

  Color _getIconColor(BuildContext context, ColorScheme colorScheme) {
    switch (type) {
      case SbInfoCardType.info:
        return colorScheme.primary;
      case SbInfoCardType.warning:
        return context.sbWarning;
      case SbInfoCardType.success:
        return context.sbSuccess;
    }
  }

  Color _getBackgroundColor(BuildContext context, ColorScheme colorScheme) {
    switch (type) {
      case SbInfoCardType.info:
        return colorScheme.primaryContainer.withValues(alpha: 0.3);
      case SbInfoCardType.warning:
        return context.sbWarningContainer;
      case SbInfoCardType.success:
        return context.sbSuccessContainer;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final iconColor = _getIconColor(context, colorScheme);
    final bgColor = _getBackgroundColor(context, colorScheme);
    final trimmedTitle = title.trim();
    final trimmedDescription = description.trim();
    final announcement = trimmedDescription.isEmpty
        ? trimmedTitle
        : '$trimmedTitle. $trimmedDescription';

    return Semantics(
      container: true,
      label: announcement,
      // The icon and both text lines are already in the label.
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(SBSpacing.md),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(SBRadius.md),
          border: Border.all(color: iconColor.withValues(alpha: 0.3), width: 1),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(_icon, color: iconColor, size: 24),
            const SizedBox(width: SBSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: SBSpacing.xxs),
                  Text(
                    description,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
