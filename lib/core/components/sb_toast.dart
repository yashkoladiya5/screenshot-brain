import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbToast {
  /// Shows a unified styled toast/snackbar for the app.
  ///
  /// Returns the controller so a caller can await dismissal, and null when
  /// there is no [ScaffoldMessenger] ancestor instead of throwing from an
  /// optional feedback path.
  static ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? show(
    BuildContext context, {
    required String message,
    bool isError = false,
    Duration duration = const Duration(seconds: 3),
    SnackBarAction? action,
    IconData? icon,
    int maxLines = 3,
    EdgeInsetsGeometry? margin,
    bool clearQueue = true,
    bool showCloseIcon = false,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final bgColor = isError
        ? colorScheme.errorContainer
        : colorScheme.secondaryContainer;
    final fgColor = isError
        ? colorScheme.onErrorContainer
        : colorScheme.onSecondaryContainer;
    final effectiveIcon =
        icon ??
        (isError ? Icons.error_outline_rounded : Icons.info_outline_rounded);

    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return null;

    // Callers that queue several status toasts can opt out of replacing the
    // current one; the default keeps the newest message visible.
    if (clearQueue) messenger.hideCurrentSnackBar();
    return messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(effectiveIcon, color: fgColor, size: SBSizes.iconSm),
            const SizedBox(width: SBSpacing.sm),
            Expanded(
              child: Text(
                message,
                maxLines: maxLines,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(color: fgColor),
              ),
            ),
          ],
        ),
        backgroundColor: bgColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SBRadius.sm),
        ),
        duration: duration,
        margin: margin ?? const EdgeInsets.all(SBSpacing.md),
        showCloseIcon: showCloseIcon || isError,
        action: action,
      ),
    );
  }
}
