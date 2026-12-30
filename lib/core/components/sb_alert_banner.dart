import 'package:flutter/material.dart';
import '../design/tokens.dart';
import '../theme/theme_extensions.dart';

/// Semantic tone of an [SbAlertBanner]: which container color and status
/// icon it uses.
enum SbAlertBannerType {
  /// Informational tone using the primary container.
  info,

  /// Success tone using the app's success container.
  success,

  /// Warning tone using the app's warning container.
  warning,

  /// Error tone using the error container.
  error,
}

/// A full-width banner announcing [message] in one of four [type] tones,
/// with an optional [title], status icon, trailing [action] and close
/// button.
///
/// The banner is announced to screen readers as a live region labelled
/// "title. message" (or [semanticLabel] when given), and its text color is
/// resolved for contrast against the painted container in both themes.
class SbAlertBanner extends StatelessWidget {
  /// The banner body copy.
  final String message;

  /// Tone controlling colors and icon; defaults to [SbAlertBannerType.info].
  final SbAlertBannerType type;

  /// Shows a dismiss button that invokes this callback; hidden when null.
  final VoidCallback? onClose;

  /// Optional widget (e.g. a retry button) shown at the trailing edge.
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
        return context.sbSuccessContainer;
      case SbAlertBannerType.warning:
        return context.sbWarningContainer;
      case SbAlertBannerType.error:
        return colorScheme.errorContainer;
    }
  }

  Color _getTextColor(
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
    final textColor = _getTextColor(colorScheme, bgColor);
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
