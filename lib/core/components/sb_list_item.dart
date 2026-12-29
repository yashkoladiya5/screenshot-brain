import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A list row: optional [leading] widget, a bold title with an optional
/// muted subtitle, an optional [trailing] control (switch, overflow menu),
/// and an optional tap target with a bottom divider.
///
/// The row is announced to screen readers as a button labelled
/// "title. subtitle" (subtitle ignored when blank), while the painted text
/// is excluded from semantics so the trailing control stays reachable and
/// the copy is not announced twice. Both texts clamp their text scale
/// factors and ellipsis after two lines.
class SbListItem extends StatelessWidget {
  /// The row's headline, limited to two lines with an ellipsis overflow.
  final String title;

  /// Optional secondary line under the title; ignored when blank.
  final String? subtitle;

  /// Optional widget painted before the text (icon, avatar, ...).
  final Widget? leading;

  /// Optional widget painted after the text (switch, menu, ...); stays
  /// tappable even when the row itself has a tap handler.
  final Widget? trailing;

  /// Called when the row is tapped; null makes the row display-only.
  final VoidCallback? onTap;

  /// Whether to paint a divider under the row; defaults to true.
  final bool showDivider;

  const SbListItem({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: onTap != null,
          label: subtitle == null || subtitle!.trim().isEmpty
              ? title
              : '$title. ${subtitle!.trim()}',
          onTap: onTap,
          // Keep the trailing control (switch, overflow menu) reachable while
          // hiding the duplicated title/subtitle text underneath the label.
          // The previous `excludeSemantics: trailing == null` either hid the
          // control or announced the copy twice.
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SBSpacing.md,
                vertical: SBSpacing.md,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: ExcludeSemantics(
                      child: Row(
                        children: [
                          if (leading != null) ...[
                            leading!,
                            const SizedBox(width: SBSpacing.md),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: colorScheme.onSurface,
                                  ),
                                  textScaler: MediaQuery.textScalerOf(
                                    context,
                                  ).clamp(maxScaleFactor: 1.3),
                                ),
                                if (subtitle != null) ...[
                                  const SizedBox(height: SBSpacing.xxs),
                                  Text(
                                    subtitle!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                    textScaler: MediaQuery.textScalerOf(
                                      context,
                                    ).clamp(maxScaleFactor: 1.2),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: SBSpacing.sm),
                    trailing!,
                  ] else if (onTap != null) ...[
                    const SizedBox(width: SBSpacing.sm),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: colorScheme.onSurfaceVariant.withValues(
                        alpha: 0.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            color: colorScheme.outlineVariant.withValues(alpha: 0.3),
            indent: leading != null
                ? (SBSpacing.md * 2 + 40)
                : SBSpacing.md, // Approximate offset
            endIndent: SBSpacing.md,
          ),
      ],
    );
  }
}
