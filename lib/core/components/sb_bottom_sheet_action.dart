import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbBottomSheetAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool isDestructive;

  /// Disables the action without removing it from the sheet.
  final bool enabled;

  /// Optional trailing widget, e.g. a badge or shortcut hint.
  final Widget? trailing;

  /// Optional screen-reader hint explaining what the action does.
  final String? semanticHint;

  /// Optional label replacing [label] in the semantics tree.
  final String? semanticLabel;

  const SbBottomSheetAction({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.isDestructive = false,
    this.enabled = true,
    this.trailing,
    this.semanticHint,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final foregroundColor = enabled
        ? (isDestructive ? colorScheme.error : colorScheme.onSurface)
        : colorScheme.onSurface.withValues(alpha: 0.38);
    final backgroundColor = isDestructive
        ? colorScheme.errorContainer.withValues(alpha: 0.2)
        : colorScheme.surfaceContainerHighest.withValues(alpha: 0.5);

    void handleTap() {
      if (!enabled) return;
      // maybePop never throws when the action is reused outside a sheet
      // or the route is already gone; the plain pop did.
      Navigator.maybePop(context);
      onTap();
    }

    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel ?? label,
      hint: semanticHint,
      onTap: enabled ? handleTap : null,
      excludeSemantics: true,
      child: InkWell(
        onTap: enabled ? handleTap : null,
        borderRadius: BorderRadius.circular(SBRadius.md),
        child: Opacity(
          opacity: enabled ? 1 : 0.6,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: SBSpacing.lg,
              vertical: SBSpacing.md,
            ),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(SBRadius.md),
            ),
            child: Row(
              children: [
                Icon(icon, color: foregroundColor, size: SBSizes.iconMd),
                const SizedBox(width: SBSpacing.md),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: foregroundColor,
                    ),
                    // Clamp like the sheet header family so a 2x scale
                    // factor cannot push the trailing slot out of the row.
                    textScaler: MediaQuery.textScalerOf(
                      context,
                    ).clamp(maxScaleFactor: 1.3),
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: SBSpacing.sm),
                  trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
