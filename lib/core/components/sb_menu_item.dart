import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbMenuItem extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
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
          child: Row(
            children: [
              ExcludeSemantics(
                child: Row(
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: SBSizes.iconSm, color: color),
                      const SizedBox(width: SBSpacing.sm),
                    ],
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
                              color: enabled
                                  ? color
                                  : color.withValues(alpha: 0.45),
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
