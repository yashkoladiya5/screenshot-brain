import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// The standard header for a bottom sheet: an optional drag handle, a bold
/// title with an optional muted subtitle, optional trailing [actions], an
/// optional close button, and a divider underneath.
///
/// The title is announced to screen readers as a header (with [semanticLabel]
/// override available), both texts clamp their text scale factor so large
/// system fonts cannot overflow the row, and a whitespace-only [subtitle]
/// renders nothing instead of an empty line.
class SbBottomSheetHeader extends StatelessWidget {
  /// The header's title, limited to two lines with an ellipsis overflow.
  final String title;

  /// Optional secondary line under the title; ignored when null or blank.
  final String? subtitle;

  /// Whether to paint the grab-handle pill above the title; defaults to
  /// true.
  final bool showDragHandle;

  /// Whether to show the trailing close button; defaults to true.
  final bool showCloseButton;

  /// Called when the close button is tapped; defaults to popping the
  /// nearest route when null.
  final VoidCallback? onClose;

  /// Extra controls rendered before the close button, e.g. a share action.
  final List<Widget> actions;

  /// Optional screen-reader label for the title.
  final String? semanticLabel;

  const SbBottomSheetHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.showDragHandle = true,
    this.showCloseButton = true,
    this.onClose,
    this.actions = const [],
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    // A whitespace-only subtitle used to render an empty line and announce
    // nothing between the title and the actions.
    final trimmedSubtitle = subtitle?.trim();
    final hasSubtitle = trimmedSubtitle != null && trimmedSubtitle.isNotEmpty;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showDragHandle)
          ExcludeSemantics(
            child: Container(
              margin: const EdgeInsets.only(
                top: SBSpacing.sm,
                bottom: SBSpacing.md,
              ),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(SBRadius.full),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(
            left: SBSpacing.md,
            right: SBSpacing.md,
            bottom: SBSpacing.md,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      label: semanticLabel ?? title,
                      excludeSemantics: true,
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textScaler: MediaQuery.textScalerOf(
                          context,
                        ).clamp(maxScaleFactor: 1.3),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    if (hasSubtitle) ...[
                      const SizedBox(height: SBSpacing.xxs),
                      Text(
                        trimmedSubtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textScaler: MediaQuery.textScalerOf(
                          context,
                        ).clamp(maxScaleFactor: 1.2),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              ...actions,
              if (showCloseButton)
                IconButton(
                  icon: Icon(
                    Icons.close_rounded,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  tooltip: 'Close',
                  onPressed: onClose ?? () => Navigator.maybePop(context),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: SBSizes.minTouchTarget,
                    minHeight: SBSizes.minTouchTarget,
                  ),
                ),
            ],
          ),
        ),
        Divider(
          height: 1,
          color: colorScheme.outlineVariant.withValues(alpha: 0.3),
        ),
      ],
    );
  }
}
