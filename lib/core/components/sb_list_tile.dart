import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbListTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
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

/// Convenience constructors for the common tile variants, so callers do not
/// repeat the same leading-icon and caption wiring.
extension SbListTileVariants on SbListTile {
  /// True when the tile has both a subtitle and a caption, i.e. it renders
  /// three text lines and needs room for them in dense lists.
  bool get isThreeLine => subtitle != null && caption != null;
}
