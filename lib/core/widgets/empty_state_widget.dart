import 'package:flutter/material.dart';

import '../design/tokens.dart';
import '../utils/context_extensions.dart';

/// Consistent empty-state presentation with an optional actionable button.
///
/// Backward compatible with the previous `(icon, title, subtitle,
/// actionLabel, onAction)` API; adds a fully custom [action] widget slot,
/// [iconSize] tuning and a screen-reader [semanticsLabel].
///
/// The body is scrollable so long copy on a small surface (320x480) never
/// clips, and the action stays reachable. The action gap matches the shared
/// error widget's retry gap so screens do not have to special-case spacing.
class EmptyStateWidget extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Optional custom action widget. Takes precedence over the built-in
  /// filled button rendered from [actionLabel] + [onAction].
  final Widget? action;

  /// Optional quieter secondary action rendered under the primary one, e.g.
  /// "Scan now" under "Clear filter". Hidden when either side is missing.
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;

  /// Badge icon size; defaults to the state-family size (40).
  final double? iconSize;

  /// Accessibility announcement; defaults to `title (+ subtitle)`.
  final String? semanticsLabel;

  /// Dense layout for empty sections inside a populated screen (e.g. "no
  /// expenses this month" under a chart): smaller badge, tighter copy.
  final bool compact;

  /// Overrides the badge icon colour; defaults to a muted on-surface tone.
  final Color? iconColor;

  /// Optional hint list rendered under the subtitle, e.g. the three things a
  /// user can do to get their first screenshot indexed. Each entry gets a
  /// leading check icon so the list reads as guidance, not prose.
  final List<String> hints;

  const EmptyStateWidget({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.action,
    this.secondaryActionLabel,
    this.onSecondaryAction,
    this.iconSize,
    this.semanticsLabel,
    this.compact = false,
    this.iconColor,
    this.hints = const <String>[],
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    final effectiveAction =
        action ??
        ((actionLabel != null && onAction != null)
            ? (compact
                  ? TextButton(
                      onPressed: onAction,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, SBSizes.minTouchTarget),
                        tapTargetSize: MaterialTapTargetSize.padded,
                      ),
                      child: Text(actionLabel!),
                    )
                  : FilledButton(
                      onPressed: onAction,
                      child: Text(actionLabel!),
                    ))
            : null);
    // A non-positive iconSize (0 from a bad constant, negative from a
    // mis-computed layout) rendered an invisible badge; treat it as absent.
    final effectiveIconSize = iconSize != null &&
            iconSize!.isFinite &&
            iconSize! > 0
        ? iconSize!.clamp(0.0, 200.0)
        : (compact ? 24.0 : 40.0);
    final padding = compact
        ? const EdgeInsets.symmetric(
            horizontal: SBSpacing.lg,
            vertical: SBSpacing.md,
          )
        : const EdgeInsets.symmetric(
            horizontal: SBSpacing.xxxl,
            vertical: SBSpacing.xxl,
          );

    return Semantics(
      container: true,
      liveRegion: true,
      label: semanticsLabel ?? [title, ?subtitle, ...hints].join('. '),
      child: Center(
        child: SingleChildScrollView(
          padding: padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // The aggregated label above covers the badge, title, subtitle
              // and hints; excluding them keeps actions independently
              // focusable without reading the copy twice.
              ExcludeSemantics(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: EdgeInsets.all(
                        compact ? SBSpacing.sm : SBSpacing.xl,
                      ),
                      decoration: BoxDecoration(
                        color: iconColor != null
                            ? Color.alphaBlend(
                                iconColor!.withValues(alpha: 0.12),
                                colorScheme.surface,
                              )
                            : colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(SBRadius.xxl),
                      ),
                      child: Icon(
                        icon,
                        size: effectiveIconSize,
                        color:
                            iconColor ??
                            colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                      ),
                    ),
                    SizedBox(height: compact ? SBSpacing.sm : SBSpacing.xl),
                    Text(
                      title,
                      style: compact
                          ? textTheme.titleSmall
                          : textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: SBSpacing.sm),
                      Text(
                        subtitle!,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                    if (hints.isNotEmpty) ...[
                      SizedBox(height: compact ? SBSpacing.sm : SBSpacing.lg),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final hint in hints)
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: SBSpacing.xs,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.check_circle_outline_rounded,
                                    size: SBSizes.iconSm,
                                    color: colorScheme.primary.withValues(
                                      alpha: 0.8,
                                    ),
                                  ),
                                  const SizedBox(width: SBSpacing.xs),
                                  Flexible(
                                    child: Text(
                                      hint,
                                      style: textTheme.bodySmall?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (effectiveAction != null) ...[
                SizedBox(height: compact ? SBSpacing.sm : SBSpacing.xxl),
                effectiveAction,
              ],
              if (secondaryActionLabel != null && onSecondaryAction != null)
                TextButton(
                  onPressed: onSecondaryAction,
                  style: TextButton.styleFrom(
                    // Secondary actions sit under the primary one where a
                    // mis-tap would trigger the wrong flow; enforce the
                    // shared minimum touch target here too.
                    minimumSize: const Size(0, SBSizes.minTouchTarget),
                    tapTargetSize: MaterialTapTargetSize.padded,
                  ),
                  child: Text(secondaryActionLabel!),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
