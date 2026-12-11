import 'package:flutter/material.dart';
import '../design/tokens.dart';
import '../theme/theme_extensions.dart';

enum SbAlertBannerType { info, success, warning, error }

class SbAlertBanner extends StatelessWidget {
  final String message;
  final SbAlertBannerType type;
  final VoidCallback? onClose;
  final Widget? action;

  /// Optional stronger heading above [message].
  final String? title;

  /// Draws a status icon before the text; on by default.
  final bool showIcon;

  /// Optional screen-reader label; defaults to the title and message.
  final String? semanticLabel;

  const SbAlertBanner({
    super.key,
    required this.message,
    this.type = SbAlertBannerType.info,
    this.onClose,
    this.action,
    this.title,
    this.showIcon = true,
    this.semanticLabel,
  });

  IconData get _icon => switch (type) {
    SbAlertBannerType.info => Icons.info_outline_rounded,
    SbAlertBannerType.success => Icons.check_circle_outline_rounded,
    SbAlertBannerType.warning => Icons.warning_amber_rounded,
    SbAlertBannerType.error => Icons.error_outline_rounded,
  };

  Color _getBackgroundColor(BuildContext context, ColorScheme colorScheme) {
    switch (type) {
      case SbAlertBannerType.info:
        return colorScheme.primaryContainer;
      case SbAlertBannerType.success:
        // Hard-coded Material 100 shades ignored dark mode entirely; the app's
        // semantic tones have matching dark containers.
        return context.sb.successContainer;
      case SbAlertBannerType.warning:
        return context.sb.warningContainer;
      case SbAlertBannerType.error:
        return colorScheme.errorContainer;
    }
  }

  Color _getTextColor(
    BuildContext context,
    ColorScheme colorScheme,
    Color background,
  ) {
    // Resolve the ink from the container actually painted: semantic tones
    // (bright green on a dark container, dark amber on a pale one) are not
    // readable in both themes when used directly as text colours.
    if (background.computeLuminance() < 0.5) return Colors.white;
    switch (type) {
      case SbAlertBannerType.info:
        return colorScheme.onPrimaryContainer;
      case SbAlertBannerType.success:
      case SbAlertBannerType.warning:
      case SbAlertBannerType.error:
        return colorScheme.onSurface;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final bgColor = _getBackgroundColor(context, colorScheme);
    final textColor = _getTextColor(context, colorScheme, bgColor);
    final announcement =
        semanticLabel ?? (title == null ? message : '$title. $message');

    return Semantics(
      container: true,
      liveRegion: true,
      label: announcement,
      excludeSemantics: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: SBSpacing.md,
          vertical: SBSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(SBRadius.sm),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showIcon) ...[
              Icon(_icon, size: SBSizes.iconMd, color: textColor),
              const SizedBox(width: SBSpacing.sm),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (title != null)
                    Text(
                      title!,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: textColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  if (title != null) const SizedBox(height: 2),
                  Text(
                    message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: textColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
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
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: textColor.withValues(alpha: 0.7),
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: SBSizes.minTouchTarget,
                  minHeight: SBSizes.minTouchTarget,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
