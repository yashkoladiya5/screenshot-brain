import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A pill-shaped tab button: the selected tab fills with the primary color
/// (on-primary label and icon, bold) while unselected tabs stay transparent
/// in the muted on-surface-variant tone, animating over
/// [SBAnimations.normal] (instant under reduced motion) with an ink ripple.
///
/// Tapping invokes [onTap] and long-pressing invokes the optional
/// [onLongPress] (e.g. tab options). [enabled] false dims the pill to 60%,
/// mutes its content to 38% on-surface, drops both handlers and removes the
/// button role from semantics so assistive tech does not try to activate an
/// inert control. Labels clamp to one line and a 1.2 text scale; the pill
/// keeps a 44 px minimum height and is announced with [semanticLabel] or the
/// visible label, its selected and enabled states, with the content
/// excluded.
class SbTabButton extends StatelessWidget {
  /// The tab text.
  final String label;

  /// Whether this tab is the selected one.
  final bool isSelected;

  /// Invoked when the tab is tapped.
  final VoidCallback onTap;

  /// Optional leading icon tinted with the tab's foreground color.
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
