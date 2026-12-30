import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// Helper for showing the app's unified dialog: a rounded surface dialog
/// with a bold [title] (text scale clamped to 1.3), scrollable [content],
/// and optional cancel/confirm buttons.
///
/// [onConfirm] runs while the dialog is still mounted; set [closeOnConfirm]
/// false when the callback performs an async operation and wants to dismiss
/// the dialog itself. [isDestructiveConfirm] paints the confirm button in
/// the error palette. [showCloseButton] and [titleTrailing] add header
/// affordances, and [insetPadding] overrides the platform inset. A
/// non-dismissible dialog must offer at least one way out (cancel, close or
/// confirm), asserted in debug builds.
class SbDialog {
  /// Shows a unified styled dialog for the app.
  ///
  /// [onConfirm] runs while the dialog is still mounted; set
  /// [closeOnConfirm] to false when the callback performs an async operation
  /// and wants to dismiss the dialog itself. [onCancel] defaults to closing.
  static Future<T?> show<T>({
    required BuildContext context,
    required String title,
    required Widget content,
    String? confirmText,
    VoidCallback? onConfirm,
    String? cancelText,
    VoidCallback? onCancel,
    bool barrierDismissible = true,
    bool isDestructiveConfirm = false,
    bool closeOnConfirm = true,
    bool showCloseButton = false,
    Widget? titleTrailing,
    EdgeInsets? insetPadding,
  }) {
    // A dialog with no barrier dismissal and no cancel/close/confirm control
    // strands the user; catch that configuration in debug builds.
    assert(
      barrierDismissible ||
          cancelText != null ||
          showCloseButton ||
          confirmText != null,
      'A non-dismissible dialog needs at least one way out.',
    );
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (BuildContext context) {
        return Dialog(
          // Defaults to the platform inset when null, so wide tablets can opt
          // into a tighter or wider dialog without rebuilding this helper.
          insetPadding: insetPadding,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SBRadius.xl),
          ),
          backgroundColor: colorScheme.surface,
          elevation: 4,
          child: Padding(
            padding: const EdgeInsets.all(SBSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          title,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                          // Same clamp as SbSectionHeader/SbCardHeader: a
                          // 2x scale factor pushed long titles out of the
                          // dialog's fixed padding on small screens.
                          textScaler: MediaQuery.textScalerOf(
                            context,
                          ).clamp(maxScaleFactor: 1.3),
                        ),
                      ),
                    ),
                    ?titleTrailing,
                    if (showCloseButton)
                      IconButton(
                        tooltip: 'Close',
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints(
                          minWidth: SBSizes.minTouchTarget,
                          minHeight: SBSizes.minTouchTarget,
                        ),
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.close_rounded, size: 20),
                      ),
                  ],
                ),
                const SizedBox(height: SBSpacing.md),
                Flexible(
                  child: SingleChildScrollView(
                    child: DefaultTextStyle(
                      style:
                          theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ) ??
                          TextStyle(color: colorScheme.onSurfaceVariant),
                      child: content,
                    ),
                  ),
                ),
                const SizedBox(height: SBSpacing.xl),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (cancelText != null) ...[
                      TextButton(
                        onPressed:
                            onCancel ?? () => Navigator.of(context).pop(),
                        style: TextButton.styleFrom(
                          foregroundColor: colorScheme.onSurfaceVariant,
                          padding: const EdgeInsets.symmetric(
                            horizontal: SBSpacing.md,
                            vertical: SBSpacing.sm,
                          ),
                        ),
                        child: Text(cancelText),
                      ),
                      const SizedBox(width: SBSpacing.sm),
                    ],
                    if (confirmText != null)
                      FilledButton(
                        onPressed: onConfirm == null
                            ? null
                            : () {
                                onConfirm();
                                if (closeOnConfirm && context.mounted) {
                                  Navigator.of(context).pop();
                                }
                              },
                        style: FilledButton.styleFrom(
                          backgroundColor: isDestructiveConfirm
                              ? colorScheme.error
                              : null,
                          foregroundColor: isDestructiveConfirm
                              ? colorScheme.onError
                              : null,
                          padding: const EdgeInsets.symmetric(
                            horizontal: SBSpacing.lg,
                            vertical: SBSpacing.sm,
                          ),
                        ),
                        child: Text(confirmText),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
