import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// Helper for showing the app's unified bottom sheet: a surface-colored
/// sheet with rounded top corners, an optional drag handle, [title] header
/// and close button, wrapping [child].
///
/// The sheet pads itself above the keyboard, keeps a minimum touch target
/// on the close button, and clamps the title's text scale to 1.3. Without a
/// title the close button still renders (top-right) when [showCloseButton]
/// is set. [onClosed] fires on every close path — pop, drag-dismiss or
/// barrier tap — so callers can refresh afterwards.
class SbBottomSheet {
  /// Shows a unified styled bottom sheet for the app.
  static Future<T?> show<T>({
    required BuildContext context,
    required Widget child,
    bool isScrollControlled = true,
    bool useRootNavigator = true,
    String? title,
    bool isDismissible = true,
    bool enableDrag = true,
    VoidCallback? onClosed,
    bool showDragHandle = true,
    bool showCloseButton = true,
    Color? barrierColor,
    Decoration? decoration,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final sheet = showModalBottomSheet<T>(
      context: context,
      isScrollControlled: isScrollControlled,
      useRootNavigator: useRootNavigator,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: barrierColor,
      builder: (BuildContext context) {
        return Container(
          decoration:
              decoration ??
              BoxDecoration(
                color: colorScheme.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(SBRadius.xl),
                ),
              ),
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showDragHandle && enableDrag) ...[
                  const SizedBox(height: SBSpacing.sm),
                  ExcludeSemantics(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ],
                if (title == null && showCloseButton) ...[
                  // Without a title the close affordance used to disappear
                  // entirely, even though the caller asked for it.
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(
                        top: SBSpacing.xs,
                        right: SBSpacing.sm,
                      ),
                      child: IconButton(
                        tooltip: 'Close',
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints(
                          minWidth: SBSizes.minTouchTarget,
                          minHeight: SBSizes.minTouchTarget,
                        ),
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.close_rounded, size: 20),
                      ),
                    ),
                  ),
                ],
                if (title != null) ...[
                  const SizedBox(height: SBSpacing.md),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: SBSpacing.lg,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: theme.textTheme.titleMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              // Clamp like the rest of the header family so
                              // a 2x accessibility scale cannot blow the
                              // single-line title out of the sheet header.
                              textScaler: MediaQuery.textScalerOf(
                                context,
                              ).clamp(maxScaleFactor: 1.3),
                            ),
                          ),
                        ),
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
                  ),
                  const SizedBox(height: SBSpacing.xs),
                  Divider(height: 1, color: colorScheme.outlineVariant),
                ] else
                  const SizedBox(height: SBSpacing.md),
                const SizedBox(height: SBSpacing.md),
                Flexible(child: child),
                const SizedBox(height: SBSpacing.md),
              ],
            ),
          ),
        );
      },
    );

    // The parameter was accepted but never called, so a caller relying on
    // "refresh after the sheet closes" never heard back. Fire it on every
    // path that closes the sheet (pop, drag-dismiss, barrier tap).
    if (onClosed == null) return sheet;
    return sheet.whenComplete(onClosed.call);
  }
}
