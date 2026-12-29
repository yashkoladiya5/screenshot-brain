import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// Toast kinds for [SbToastMessage].
enum SbToastType {
  /// Confirmation; green surface with a check icon.
  success,

  /// Failure; error-colored surface with an error icon.
  error,

  /// Caution; orange surface with a warning icon.
  warning,

  /// Neutral notice; primary-colored surface with an info icon.
  info,
}

/// A toast banner: a colored pill with a type icon, the message and an
/// optional close button.
///
/// The banner is announced to screen readers as a live region carrying the
/// message, with the visual row excluded so the copy is not announced
/// twice. [customIcon] replaces the type's default glyph; the message
/// expands to fill the available width and ellipses rather than overflowing.
class SbToastMessage extends StatelessWidget {
  /// The toast's message.
  final String message;

  /// The toast's kind, which picks the surface color and default icon;
  /// defaults to [SbToastType.info].
  final SbToastType type;

  /// Called when the close button is tapped; when null no close button is
  /// shown.
  final VoidCallback? onClose;

  /// Optional icon replacing the type's default glyph.
  final Widget? customIcon;

  const SbToastMessage({
    super.key,
    required this.message,
    this.type = SbToastType.info,
    this.onClose,
    this.customIcon,
  });

  Color _getBackgroundColor(ColorScheme colorScheme) {
    switch (type) {
      case SbToastType.success:
        return Colors.green.shade800;
      case SbToastType.error:
        return colorScheme.error;
      case SbToastType.warning:
        return Colors.orange.shade800;
      case SbToastType.info:
        return colorScheme.primary;
    }
  }

  IconData _getDefaultIcon() {
    switch (type) {
      case SbToastType.success:
        return Icons.check_circle_rounded;
      case SbToastType.error:
        return Icons.error_rounded;
      case SbToastType.warning:
        return Icons.warning_rounded;
      case SbToastType.info:
        return Icons.info_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final backgroundColor = _getBackgroundColor(colorScheme);

    return Semantics(
      container: true,
      liveRegion: true,
      label: message,
      // The visual row repeats the label; excluding it stops a screen reader
      // announcing the toast twice.
      excludeSemantics: true,
      child: Container(
        margin: const EdgeInsets.symmetric(
          horizontal: SBSpacing.lg,
          vertical: SBSpacing.sm,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: SBSpacing.md,
          vertical: 12.0,
        ),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(SBRadius.lg),
          boxShadow: [
            BoxShadow(
              color: backgroundColor.withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          // A min-size Row cannot host the Expanded message: under an
          // unbounded parent it asserts during layout.
          mainAxisSize: MainAxisSize.max,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            customIcon ??
                Icon(_getDefaultIcon(), color: Colors.white, size: 24),
            const SizedBox(width: SBSpacing.sm),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (onClose != null) ...[
              const SizedBox(width: SBSpacing.sm),
              // A 20px glyph alone misses the 44px touch target and announced
              // as an unlabelled control.
              IconButton(
                tooltip: 'Dismiss',
                onPressed: onClose,
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.close_rounded,
                  color: Colors.white70,
                  size: 20,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
