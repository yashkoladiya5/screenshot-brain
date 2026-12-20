import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbTabButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final IconData? icon;

  /// Optional long-press handler, e.g. to reveal tab options.
  final VoidCallback? onLongPress;

  /// Disabled tabs stay visible but are skipped by pointer and semantics.
  final bool enabled;

  /// Optional accessibility label when [label] is abbreviated.
  final String? semanticLabel;

  const SbTabButton({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
    this.onLongPress,
    this.enabled = true,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final foreground = isSelected
        ? colorScheme.onPrimary
        : colorScheme.onSurfaceVariant;
    final disabledForeground = colorScheme.onSurface.withValues(alpha: 0.38);

    return Semantics(
      // A disabled tab is not actionable; announcing it as a button made
      // screen-reader users try to activate an inert control.
      button: enabled,
      selected: isSelected,
      enabled: enabled,
      label: semanticLabel ?? label,
      excludeSemantics: true,
      child: Opacity(
        opacity: enabled ? 1 : 0.6,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: enabled ? onTap : null,
            onLongPress: enabled ? onLongPress : null,
            borderRadius: BorderRadius.circular(SBRadius.full),
            child: AnimatedContainer(
              duration: SBAnimations.respectReducedMotion(
                context,
                SBAnimations.normal,
              ),
              curve: Curves.easeInOut,
              constraints: const BoxConstraints(
                minHeight: SBSizes.minTouchTarget,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: SBSpacing.lg,
                vertical: SBSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: isSelected ? colorScheme.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(SBRadius.full),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(
                      icon,
                      size: SBSizes.iconSm + 2,
                      color: enabled ? foreground : disabledForeground,
                    ),
                    const SizedBox(width: SBSpacing.xs),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textScaler: MediaQuery.textScalerOf(
                        context,
                      ).clamp(maxScaleFactor: 1.2),
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: enabled ? foreground : disabledForeground,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
