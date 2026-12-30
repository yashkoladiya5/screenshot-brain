import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A collapsible section built on [ExpansionTile]: a tappable [title] row
/// with an optional [leading] widget and [subtitle], revealing [child] when
/// opened over the standard Material duration.
///
/// The tile is keyed to [initiallyExpanded] and [title] so a parent can
/// reset sections by flipping the flag. Title and subtitle are each clamped
/// to two lines with ellipsis and capped text scales (1.3 / 1.2). The
/// expansion chevron uses the theme's primary when open and the
/// on-surface-variant color when collapsed; the tile divider is hidden.
class SbAccordion extends StatelessWidget {
  /// The section headline shown in the always-visible row.
  final String title;

  /// The content revealed when the section is expanded.
  final Widget child;

  /// Whether the section starts expanded; defaults to false.
  final bool initiallyExpanded;

  /// Optional widget shown before the title (e.g. an icon).
  final Widget? leading;

  /// Muted line under the title for context.
  final String? subtitle;

  /// Notifies the owner when the section is opened or closed.
  final ValueChanged<bool>? onExpansionChanged;

  const SbAccordion({
    super.key,
    required this.title,
    required this.child,
    this.initiallyExpanded = false,
    this.leading,
    this.subtitle,
    this.onExpansionChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final trimmedSubtitle = subtitle?.trim();
    final hasSubtitle = trimmedSubtitle != null && trimmedSubtitle.isNotEmpty;

    return Theme(
      data: theme.copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        // ExpansionTile caches its initial state; keying the tile to the
        // requested initial value lets a parent reset sections.
        key: ValueKey('$initiallyExpanded-$title'),
        title: Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
          ),
          textScaler: MediaQuery.textScalerOf(context).clamp(
            maxScaleFactor: 1.3,
          ),
        ),
        subtitle: hasSubtitle
            ? Text(
                trimmedSubtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textScaler: MediaQuery.textScalerOf(context).clamp(
                  maxScaleFactor: 1.2,
                ),
              )
            : null,
        onExpansionChanged: onExpansionChanged,
        leading: leading,
        initiallyExpanded: initiallyExpanded,
        iconColor: colorScheme.primary,
        collapsedIconColor: colorScheme.onSurfaceVariant,
        tilePadding: const EdgeInsets.symmetric(
          horizontal: SBSpacing.md,
          vertical: SBSpacing.xs,
        ),
        childrenPadding: const EdgeInsets.only(
          left: SBSpacing.md,
          right: SBSpacing.md,
          bottom: SBSpacing.md,
        ),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [child],
      ),
    );
  }
}
