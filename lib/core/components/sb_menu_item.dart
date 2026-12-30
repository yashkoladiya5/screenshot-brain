import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A menu row: an optional small [icon], a [label] (two lines max),
/// optional [subtitle], and an optional [trailing] widget, all inside a
/// tappable InkWell.
///
/// [isDestructive] paints the icon and label in the error palette; [enabled]
/// false dims everything to 45% and drops the row's button semantics along
/// with its taps. The row is announced to screen readers as a button with
/// "label. subtitle" (or just the label), with the visible text and icon
/// excluded to avoid a double read.
class SbMenuItem extends StatelessWidget {
  /// Row headline, clamped to two lines with ellipsis.
  final String label;

  /// Optional small icon before the label, tinted with the row color.
  final IconData? icon;

  /// Invoked when the row is tapped; null keeps it non-interactive.
  final VoidCallback? onTap;

  /// Renders the icon and label in the error palette for destructive
  /// actions.
  final bool isDestructive;

  /// Optional muted description under the label.
  final String? subtitle;

  /// Optional trailing widget (shortcut hint, chevron).
  final Widget? trailing;

  /// Disables the row and dims it.
  final bool enabled;

  const SbMenuItem({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.isDestructive = false,
    this.subtitle,
    this.trailing,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final color = isDestructive ? colorScheme.error : colorScheme.onSurface;
    final label = subtitle == null || subtitle!.isEmpty
        ? this.label
        : '${this.label}. $subtitle';

    return Semantics(
      button: onTap != null,
      enabled: enabled,
      label: label,
      onTap: enabled ? onTap : null,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SBSpacing.md,
            vertical: SBSpacing.sm,
          ),
          // The label Column must expand in the OUTER row: an Expanded
          // inside a non-flex child Row received unbounded width and
          // asserted during layout.
          child: Row(
            children: [
              ExcludeSemantics(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: SBSizes.iconSm, color: color),
                      const SizedBox(width: SBSpacing.sm),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      this.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: enabled ? color : color.withValues(alpha: 0.45),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (subtitle case final subtitle?)
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: enabled
                              ? colorScheme.onSurfaceVariant
                              : colorScheme.onSurfaceVariant.withValues(
                                  alpha: 0.45,
                                ),
                        ),
                      ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}
