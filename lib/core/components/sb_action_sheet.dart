import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// One row in an [SbActionSheet]: a [title], optional [icon] and
/// [subtitle], and the [onTap] invoked after the sheet closes.
///
/// [isDestructive] paints the row in the error palette; [enabled] false
/// dims the row to 45% and ignores taps.
class SbActionSheetItem {
  /// Row headline; announced together with [subtitle].
  final String title;

  /// Optional leading icon, tinted like the row title.
  final IconData? icon;

  /// Invoked after the sheet has been popped.
  final VoidCallback onTap;

  /// Renders the row in the error palette for destructive actions.
  final bool isDestructive;

  /// Optional one-line explanation under the title (e.g. "Cannot be undone").
  final String? subtitle;

  /// Dims the row and ignores taps, for actions currently unavailable.
  final bool enabled;

  const SbActionSheetItem({
    required this.title,
    required this.onTap,
    this.icon,
    this.isDestructive = false,
    this.subtitle,
    this.enabled = true,
  });
}

/// An iOS-style action sheet: a rounded card of [actions] with an optional
/// [title]/[message] header, plus a separate Cancel button below.
///
/// Tapping an action pops the sheet before invoking it; Cancel pops and
/// calls [onCancel]. The content scrolls when the action list is taller than
/// the screen, and every row and the Cancel button are exposed to screen
/// readers as buttons. Use [show] to present it as a modal bottom sheet.
class SbActionSheet extends StatelessWidget {
  /// Optional header shown above the actions.
  final String? title;

  /// Optional secondary copy under [title].
  final String? message;

  /// The action rows, separated by dividers.
  final List<SbActionSheetItem> actions;

  /// Invoked when Cancel is tapped, after the sheet is popped.
  final VoidCallback? onCancel;

  const SbActionSheet({
    super.key,
    this.title,
    this.message,
    required this.actions,
    this.onCancel,
  });

  static Future<void> show(
    BuildContext context, {
    String? title,
    String? message,
    required List<SbActionSheetItem> actions,
    VoidCallback? onCancel,
  }) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => SbActionSheet(
        title: title,
        message: message,
        actions: actions,
        onCancel: onCancel,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Add safe area padding at the bottom for modern devices
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(
        left: SBSpacing.md,
        right: SBSpacing.md,
        bottom: bottomPadding > 0 ? bottomPadding : SBSpacing.md,
      ),
      // A long action list (share targets, export formats) used to overflow
      // the sheet with no way to reach the cancel button.
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Main Actions Container
            Container(
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(SBRadius.xl),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (title != null || message != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: SBSpacing.lg,
                        vertical: SBSpacing.md,
                      ),
                      child: Column(
                        children: [
                          if (title != null)
                            Semantics(
                              header: true,
                              child: Text(
                                title!,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          if (title != null && message != null)
                            const SizedBox(height: 4),
                          if (message != null)
                            Text(
                              message!,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                  if (title != null || message != null)
                    Divider(
                      height: 1,
                      color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ...List.generate(actions.length, (index) {
                    final action = actions[index];
                    final isLast = index == actions.length - 1;
                    final itemColor = action.isDestructive
                        ? colorScheme.error
                        : colorScheme.primary;

                    final actionLabel = action.subtitle == null
                        ? action.title
                        : '${action.title}. ${action.subtitle}';
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Semantics(
                          button: true,
                          enabled: action.enabled,
                          label: actionLabel,
                          onTap: action.enabled
                              ? () {
                                  Navigator.maybePop(context);
                                  action.onTap();
                                }
                              : null,
                          excludeSemantics: true,
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: action.enabled
                                  ? () {
                                      // `pop` throws when the sheet's route is
                                      // already gone; maybePop is the safe
                                      // equivalent used by the semantics path.
                                      Navigator.maybePop(context);
                                      action.onTap();
                                    }
                                  : null,
                              borderRadius: BorderRadius.only(
                                bottomLeft: isLast
                                    ? const Radius.circular(SBRadius.xl)
                                    : Radius.zero,
                                bottomRight: isLast
                                    ? const Radius.circular(SBRadius.xl)
                                    : Radius.zero,
                              ),
                              child: Opacity(
                                opacity: action.enabled ? 1 : 0.45,
                                child: Container(
                                  width: double.infinity,
                                  constraints: const BoxConstraints(
                                    minHeight: SBSizes.minTouchTarget,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: SBSpacing.lg,
                                    vertical: SBSpacing.md,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      if (action.icon != null) ...[
                                        Icon(
                                          action.icon,
                                          color: itemColor,
                                          size: 20,
                                        ),
                                        const SizedBox(width: SBSpacing.sm),
                                      ],
                                      Flexible(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              action.title,
                                              style: theme.textTheme.titleMedium
                                                  ?.copyWith(
                                                    color: itemColor,
                                                    fontWeight:
                                                        action.isDestructive
                                                        ? FontWeight.w600
                                                        : FontWeight.w500,
                                                  ),
                                            ),
                                            if (action.subtitle != null)
                                              Text(
                                                action.subtitle!,
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                      color: colorScheme
                                                          .onSurfaceVariant,
                                                    ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (!isLast)
                          Divider(
                            height: 1,
                            color: colorScheme.outlineVariant.withValues(
                              alpha: 0.5,
                            ),
                          ),
                      ],
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: SBSpacing.sm),
            // Cancel Button Container
            Container(
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: BorderRadius.circular(SBRadius.xl),
              ),
              child: Semantics(
                button: true,
                label: 'Cancel',
                onTap: () {
                  Navigator.maybePop(context);
                  onCancel?.call();
                },
                excludeSemantics: true,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      Navigator.maybePop(context);
                      onCancel?.call();
                    },
                    borderRadius: BorderRadius.circular(SBRadius.xl),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        vertical: SBSpacing.md,
                      ),
                      child: Text(
                        'Cancel',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
