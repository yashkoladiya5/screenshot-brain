import 'package:flutter/material.dart';
import '../design/tokens.dart';
import '../theme/theme_extensions.dart';

/// Semantic tone of an [SbNotificationBanner]: which container color and
/// status icon it uses.
enum SbNotificationType {
  /// Informational tone using the primary container.
  info,

  /// Success tone using the app's success container.
  success,

  /// Warning tone using the app's warning container.
  warning,

  /// Error tone using the error container.
  error,
}

/// A notification banner: a tinted, rounded pill with a status [icon],
/// [message], optional bold [title], optional [action] widget and an
/// optional close button, colored by [type].
///
/// The ink is picked for contrast — dark containers get white, light
/// containers keep the scheme's on-surface tone — and the default icon
/// follows the tone unless one is given. The banner is announced to screen
/// readers as a live region "title. message" (or just the message), with
/// the visible text excluded. [onClose] null hides the dismiss button.
class SbNotificationBanner extends StatelessWidget {
  /// The banner body copy.
  final String message;

  /// Tone controlling colors and the default icon; defaults to
  /// [SbNotificationType.info].
  final SbNotificationType type;

  /// Invoked by the dismiss button; null hides the button.
  final VoidCallback? onClose;

  /// Overrides the default status icon for [type].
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
        return context.sbSuccessContainer;
      case SbNotificationType.warning:
        return context.sbWarningContainer;
      case SbNotificationType.error:
        return colorScheme.errorContainer;
    }
  }

  Color _getForegroundColor(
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
    final fg = _getForegroundColor(colorScheme, bg);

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
