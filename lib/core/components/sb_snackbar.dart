import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbSnackbar {
  /// Shows a standardized snackbar with the design system tokens.
  ///
  /// Returns the controller so a caller can await dismissal, and null when
  /// there is no [ScaffoldMessenger] ancestor (a snackbar is non-critical
  /// feedback, so that case is skipped instead of throwing).
  static ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? show(
    BuildContext context, {
    required String message,
    bool isError = false,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 4),
    bool showCloseIcon = false,
    IconData? icon,
    EdgeInsetsGeometry? margin,
    bool clearQueue = true,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final backgroundColor = isError
        ? colorScheme.error
        : colorScheme.inverseSurface;
    final textColor = isError
        ? colorScheme.onError
        : colorScheme.onInverseSurface;
    final actionColor = isError
        ? colorScheme.onError
        : colorScheme.inversePrimary;

    // ScaffoldMessenger.of throws when the caller has no messenger ancestor;
    // a snackbar is non-critical feedback, so skip silently instead.
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return null;

    if (clearQueue) messenger.hideCurrentSnackBar();

    return messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, color: textColor, size: SBSizes.iconMd),
              const SizedBox(width: SBSpacing.sm),
            ],
            Expanded(
              child: Text(
                message,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(color: textColor),
              ),
            ),
          ],
        ),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SBRadius.sm),
        ),
        margin: margin ?? const EdgeInsets.all(SBSpacing.md),
        duration: duration,
        showCloseIcon: showCloseIcon || isError,
        dismissDirection: DismissDirection.horizontal,
        // A label without a callback rendered a dead action button.
        action: actionLabel != null && onAction != null
            ? SnackBarAction(
                label: actionLabel,
                textColor: actionColor,
                onPressed: onAction,
              )
            : null,
      ),
    );
  }
}
