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

  /// Badge icon size; defaults to the state-family size (40).
  final double? iconSize;

  /// Accessibility announcement; defaults to `title (+ subtitle)`.
  final String? semanticsLabel;

  /// Dense layout for empty sections inside a populated screen (e.g. "no
  /// expenses this month" under a chart): smaller badge, tighter copy.
  final bool compact;

  /// Overrides the badge icon colour; defaults to a muted on-surface tone.
  final Color? iconColor;

  const EmptyStateWidget({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.action,
    this.iconSize,
    this.semanticsLabel,
    this.compact = false,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    final effectiveAction =
        action ??
        ((actionLabel != null && onAction != null)
            ? (compact
                  ? TextButton(onPressed: onAction, child: Text(actionLabel!))
                  : FilledButton(
                      onPressed: onAction,
                      child: Text(actionLabel!),
                    ))
            : null);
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
      label: semanticsLabel ?? (subtitle == null ? title : '$title. $subtitle'),
      child: Center(
        child: SingleChildScrollView(
          padding: padding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.all(compact ? SBSpacing.sm : SBSpacing.xl),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(SBRadius.xxl),
                ),
                child: Icon(
                  icon,
                  size: iconSize ?? (compact ? 24 : 40),
                  color:
                      iconColor ??
                      colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                ),
              ),
              SizedBox(height: compact ? SBSpacing.sm : SBSpacing.xl),
              Text(
                title,
                style: compact ? textTheme.titleSmall : textTheme.headlineSmall,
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
              if (effectiveAction != null) ...[
                SizedBox(height: compact ? SBSpacing.sm : SBSpacing.xxl),
                effectiveAction,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
