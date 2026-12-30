import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// The app's standard list row: a bold one-line [title], optional
/// [subtitle] (two lines) and [caption] (one line), optional [leading] and
/// [trailing] widgets, all inside a tappable InkWell row.
///
/// [isDestructive] paints the title, subtitle and leading icon in the error
/// palette; [enabled] false dims every element to 40% and drops the row's
/// button semantics along with its taps. [dense] tightens the vertical
/// padding for closely stacked rows. Leading icons inherit the row's color
/// and size, and trailing icons are muted; title and subtitle clamp their
/// text scales to 1.3 / 1.2.
class SbListTile extends StatelessWidget {
  /// Bold headline, clamped to one line with ellipsis.
  final String title;

  /// Optional supporting line under the title, clamped to two lines.
  final String? subtitle;

  /// Optional leading widget (icons inherit the row's color and size).
  final Widget? leading;

  /// Optional trailing widget (icons are muted and smaller).
  final Widget? trailing;

  /// Invoked when the row is tapped; null keeps the row non-interactive.
  final VoidCallback? onTap;

  /// Renders the copy in the error palette for destructive actions.
  final bool isDestructive;

  /// Secondary trailing line under the subtitle (e.g. a timestamp).
  final String? caption;

  /// Dims the row and ignores taps.
  final bool enabled;

  /// Dense vertical padding for list tiles stacked closely.
  final bool dense;

  const SbListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.isDestructive = false,
    this.caption,
    this.enabled = true,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final titleColor = !enabled
        ? colorScheme.onSurface.withValues(alpha: 0.4)
        : (isDestructive ? colorScheme.error : colorScheme.onSurface);
    final subtitleColor = !enabled
        ? colorScheme.onSurfaceVariant.withValues(alpha: 0.4)
        : (isDestructive
              ? colorScheme.error.withValues(alpha: 0.8)
              : colorScheme.onSurfaceVariant);
    final iconColor = !enabled
        ? colorScheme.onSurfaceVariant.withValues(alpha: 0.4)
        : (isDestructive ? colorScheme.error : colorScheme.primary);

    return Semantics(
      container: true,
      // A disabled row with a non-null onTap used to be announced as an
      // actionable button even though the InkWell ignored every tap.
      button: enabled && onTap != null,
      enabled: enabled,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(SBRadius.sm),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: SBSpacing.md,
              vertical: dense ? SBSpacing.xs : SBSpacing.sm,
            ),
            child: Row(
              children: [
                if (leading != null) ...[
                  IconTheme(
                    data: IconThemeData(color: iconColor, size: SBSizes.iconMd),
                    child: leading!,
                  ),
                  const SizedBox(width: SBSpacing.md),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: titleColor,
                          fontWeight: FontWeight.w600,
                        ),
                        textScaler: MediaQuery.textScalerOf(
                          context,
                        ).clamp(maxScaleFactor: 1.3),
                      ),
                      if (subtitle != null) ...[
                        // One gap, not two: the SizedBox plus the Padding below
                        // doubled the title/subtitle spacing in every row.
                        const SizedBox(height: SBSpacing.xxs),
                        Text(
                          subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: subtitleColor,
                          ),
                          textScaler: MediaQuery.textScalerOf(
                            context,
                          ).clamp(maxScaleFactor: 1.2),
                        ),
                      ],
                      if (caption != null) ...[
                        const SizedBox(height: SBSpacing.xxs),
                        Text(
                          caption!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: subtitleColor,
                          ),
                          textScaler: MediaQuery.textScalerOf(
                            context,
                          ).clamp(maxScaleFactor: 1.2),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: SBSpacing.md),
                  IconTheme(
                    data: IconThemeData(
                      color: colorScheme.onSurfaceVariant,
                      size: SBSizes.iconSm,
                    ),
                    child: trailing!,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
