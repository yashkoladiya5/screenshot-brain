import 'package:flutter/material.dart';
import '../design/tokens.dart';
import '../theme/theme_extensions.dart';

enum SbNotificationType { info, success, warning, error }

class SbNotificationBanner extends StatelessWidget {
  final String message;
  final SbNotificationType type;
  final VoidCallback? onClose;
  final IconData? icon;

  /// Stronger heading above the message.
  final String? title;

  /// Optional inline action (retry, undo) rendered before the close glyph.
  final Widget? action;

  const SbNotificationBanner({
    super.key,
    required this.message,
    this.type = SbNotificationType.info,
    this.onClose,
    this.icon,
    this.title,
    this.action,
  });

  Color _getBackgroundColor(BuildContext context, ColorScheme colorScheme) {
    switch (type) {
      case SbNotificationType.info:
        return colorScheme.primaryContainer;
      case SbNotificationType.success:
        return context.sb.successContainer;
      case SbNotificationType.warning:
        return context.sb.warningContainer;
      case SbNotificationType.error:
        return colorScheme.errorContainer;
    }
  }

  Color _getForegroundColor(
    BuildContext context,
    ColorScheme colorScheme,
    Color background,
  ) {
    // Same readable-ink rule as SbAlertBanner: dark containers get white,
    // light containers keep the scheme's on-surface ink.
    if (background.computeLuminance() < 0.5) return Colors.white;
    switch (type) {
      case SbNotificationType.info:
        return colorScheme.onPrimaryContainer;
      case SbNotificationType.success:
      case SbNotificationType.warning:
      case SbNotificationType.error:
        return colorScheme.onSurface;
    }
  }

  IconData _getDefaultIcon() {
    if (icon != null) return icon!;
    switch (type) {
      case SbNotificationType.info:
        return Icons.info_outline_rounded;
      case SbNotificationType.success:
        return Icons.check_circle_outline_rounded;
      case SbNotificationType.warning:
        return Icons.warning_amber_rounded;
      case SbNotificationType.error:
        return Icons.error_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final bg = _getBackgroundColor(context, colorScheme);
    final fg = _getForegroundColor(context, colorScheme, bg);

    return Semantics(
      container: true,
      liveRegion: true,
      label: title == null ? message : '$title. $message',
      excludeSemantics: true,
      child: Container(
        margin: const EdgeInsets.symmetric(
          horizontal: SBSpacing.md,
          vertical: SBSpacing.sm,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: SBSpacing.md,
          vertical: SBSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(SBRadius.md),
          border: Border.all(color: fg.withValues(alpha: 0.2), width: 1),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(_getDefaultIcon(), color: fg, size: SBSizes.iconMd),
            const SizedBox(width: SBSpacing.md),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 2.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (title != null)
                      Text(
                        title!,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: fg,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    Text(
                      message,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (action != null) ...[
              const SizedBox(width: SBSpacing.sm),
              action!,
            ],
            if (onClose != null) ...[
              const SizedBox(width: SBSpacing.sm),
              IconButton(
                tooltip: 'Dismiss',
                onPressed: onClose,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(
                  minWidth: SBSizes.minTouchTarget,
                  minHeight: SBSizes.minTouchTarget,
                ),
                icon: Icon(
                  Icons.close_rounded,
                  color: fg,
                  size: SBSizes.iconSm,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
