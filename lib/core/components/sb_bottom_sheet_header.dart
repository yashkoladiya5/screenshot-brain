import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbBottomSheetHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool showDragHandle;
  final bool showCloseButton;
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
