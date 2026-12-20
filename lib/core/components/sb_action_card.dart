import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbActionCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final VoidCallback onTap;
  final bool isDestructive;

  /// Optional trailing chevron/action widget on the right.
  final Widget? trailing;

  /// Dims and disables the card, e.g. when the action is unavailable.
  final bool enabled;

  const SbActionCard({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.onTap,
    this.isDestructive = false,
    this.trailing,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final iconColor = isDestructive ? colorScheme.error : colorScheme.primary;
    final iconBgColor = isDestructive
        ? colorScheme.errorContainer.withValues(alpha: 0.5)
        : colorScheme.primaryContainer.withValues(alpha: 0.5);

    final trimmedDescription = description.trim();
    final card = Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SBRadius.md),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.3),
          ),
        ),
        color: colorScheme.surface,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.all(SBSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  // The card's Semantics label already carries title and
                  // description; excluding this subtree keeps the trailing
                  // action (switch, menu) reachable without reading the copy
                  // twice.
                  child: ExcludeSemantics(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(SBSpacing.sm),
                          decoration: BoxDecoration(
                            color: iconBgColor,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            icon,
                            color: iconColor,
                            size: SBSizes.iconLg,
                          ),
                        ),
                        const SizedBox(width: SBSpacing.md),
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
                                  color: isDestructive
                                      ? colorScheme.error
                                      : colorScheme.onSurface,
                                ),
                                textScaler: MediaQuery.textScalerOf(
                                  context,
                                ).clamp(maxScaleFactor: 1.3),
                              ),
                              if (trimmedDescription.isNotEmpty) ...[
                                const SizedBox(height: SBSpacing.xxs),
                                Text(
                                  description,
                                  maxLines: 3,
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
                const SizedBox(width: SBSpacing.sm),
                trailing ??
                    Icon(
                      Icons.chevron_right_rounded,
                      color: colorScheme.onSurfaceVariant.withValues(
                        alpha: enabled ? 0.5 : 0.25,
                      ),
                    ),
              ],
            ),
          ),
        ),
      );

    // The doc promises "dims and disables"; actually dimming the whole card
    // makes the disabled state legible instead of just unresponsive.
    final dimmed = Opacity(opacity: enabled ? 1.0 : 0.5, child: card);
    return Semantics(
      button: enabled,
      enabled: enabled,
      label: trimmedDescription.isEmpty
          ? title.trim()
          : '${title.trim()}. $trimmedDescription',
      onTap: enabled ? onTap : null,
      child: dimmed,
    );
  }
}
