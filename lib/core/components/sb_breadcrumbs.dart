import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A horizontal breadcrumb trail of [paths] separated by chevrons: the last
/// crumb renders in on-surface text, the others in primary, and the row
/// scrolls horizontally when it overflows.
///
/// With [onPathTapped] set, every crumb except the last becomes a button
/// labelled `Go to <crumb>` reporting its original index; without it the
/// whole trail is announced as one static "Breadcrumb: a, b, c" label.
/// [maxVisible] greater than 2 collapses the middle crumbs into "Root …
/// Leaf" (0 disables collapsing). Requires at least one path; an empty list
/// renders nothing.
class SbBreadcrumbs extends StatelessWidget {
  /// The trail from root to leaf, displayed left to right.
  final List<String> paths;

  /// Called with the tapped crumb's index; null makes the trail static.
  final ValueChanged<int>? onPathTapped;

  /// Maximum number of crumbs to render before collapsing the middle into an
  /// ellipsis, keeping the root and leaf visible on narrow screens. 0 disables
  /// collapsing.
  final int maxVisible;

  const SbBreadcrumbs({
    super.key,
    required this.paths,
    this.onPathTapped,
    this.maxVisible = 0,
  }) : assert(paths.length > 0);

  @override
  Widget build(BuildContext context) {
    // Release builds strip the constructor assert; an empty trail would make
    // the generated index arithmetic negative and crash the row.
    if (paths.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    // Collapse the middle crumbs to `Root … Leaf` when the trail is longer
    // than the caller's budget; `onPathTapped` still receives original indices
    // for the crumbs that remain.
    var visiblePaths = paths;
    var collapsed = false;
    if (maxVisible > 2 && paths.length > maxVisible) {
      visiblePaths = [
        paths.first,
        '…',
        ...paths.sublist(paths.length - (maxVisible - 2)),
      ];
      collapsed = true;
    }

    // The generated trail describes a static breadcrumb; when crumbs are
    // tappable each one carries its own label and the group label would be
    // announced twice. Keep the summary only for the static case.
    final interactive = onPathTapped != null;
    return Semantics(
      container: true,
      explicitChildNodes: interactive,
      label: interactive ? null : 'Breadcrumb: ${paths.join(', ')}',
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(visiblePaths.length * 2 - 1, (index) {
            final isSeparator = index % 2 != 0;
            final pathIndex = index ~/ 2;

            if (isSeparator) {
              return ExcludeSemantics(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SBSpacing.xxs,
                  ),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: SBSizes.iconSm,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                ),
              );
            }

            final isLast = pathIndex == visiblePaths.length - 1;
            final isEllipsis = collapsed && pathIndex == 1;
            final color = isLast ? colorScheme.onSurface : colorScheme.primary;
            final weight = isLast ? FontWeight.w600 : FontWeight.normal;

            final child = Text(
              visiblePaths[pathIndex],
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textScaler: MediaQuery.textScalerOf(
                context,
              ).clamp(maxScaleFactor: 1.2),
              style: textTheme.labelLarge?.copyWith(
                color: color,
                fontWeight: weight,
              ),
            );

            if (!isLast && !isEllipsis && onPathTapped != null) {
              final originalIndex = collapsed
                  ? (pathIndex == 0
                        ? 0
                        : paths.length - (visiblePaths.length - pathIndex))
                  : pathIndex;
              return Semantics(
                button: true,
                label: 'Go to ${visiblePaths[pathIndex]}',
                child: InkWell(
                  onTap: () => onPathTapped!(originalIndex),
                  borderRadius: BorderRadius.circular(SBRadius.sm),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: SBSpacing.xxs,
                      vertical: SBSpacing.xxs,
                    ),
                    child: child,
                  ),
                ),
              );
            }

            return Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SBSpacing.xxs,
                vertical: SBSpacing.xxs,
              ),
              child: child,
            );
          }),
        ),
      ),
    );
  }
}
