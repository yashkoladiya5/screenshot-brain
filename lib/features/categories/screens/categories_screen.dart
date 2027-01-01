import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/category_provider.dart';
import '../../screenshots/providers/screenshot_provider.dart';
import '../../../core/router/app_router.dart';
import '../../../core/design/tokens.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../core/components/sb_card.dart';
import '../../../core/theme/category_style.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/utils/scroll_utils.dart';

/// The categories overview: a grid of every canonical category with its
/// screenshot count, ordered deterministically by usage (count descending,
/// then canonical vocabulary order, then alphabetical), with a popup menu
/// to switch to name sorting.
///
/// Shows a summary line of how many categories are in use, pulls to refresh
/// by invalidating the counts provider, and renders loading, error (with
/// retry) and empty states — the empty state's action starts a scan. Tapping
/// a category opens its screenshot grid.
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final countsAsync = ref.watch(categoryCountsProvider);
    final sortByName = ref.watch(categorySortByNameProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Categories'),
        actions: [
          PopupMenuButton<bool>(
            key: const Key('categorySortMenu'),
            tooltip: 'Sort categories',
            icon: const Icon(Icons.sort_rounded),
            onSelected: (value) =>
                ref.read(categorySortByNameProvider.notifier).state = value,
            itemBuilder: (context) => [
              CheckedPopupMenuItem<bool>(
                value: false,
                checked: !sortByName,
                child: const Text('Most used'),
              ),
              CheckedPopupMenuItem<bool>(
                value: true,
                checked: sortByName,
                child: const Text('Name (A-Z)'),
              ),
            ],
          ),
        ],
      ),
      body: countsAsync.when(
        loading: () => const LoadingWidget(
          detail: 'Grouping screenshots by category',
          message: 'Loading categories...',
          icon: Icons.category_rounded,
        ),
        error: (error, stack) {
          // Technical detail stays in the logs (repo-wide debugPrint pattern);
          // the user sees a short, actionable sentence instead of a dump.
          debugPrint('[Categories] Could not load categories: $error\n$stack');
          return AppErrorWidget(
            title: 'Could not load categories',
            message: "We couldn't load your categories. Please try again.",
            icon: Icons.category_outlined,
            onRetry: () => ref.invalidate(categoryCountsProvider),
          );
        },
        data: (counts) {
          final totalScreenshots = totalCategoryCount(counts);
          if (totalScreenshots == 0) {
            return EmptyStateWidget(
              icon: Icons.folder_open_rounded,
              title: 'No categorized screenshots yet',
              subtitle:
                  'Scan your screenshots and they will be grouped here automatically',
              actionLabel: 'Scan Now',
              onAction: () => ref.read(scanScreenshotsProvider.notifier).scan(),
            );
          }
          // Render in the provider's deterministic order (count desc, then
          // canonical vocabulary, then alphabetical), keeping zero-count
          // canonical categories on screen and surfacing unknown labels.
          final ordered = orderCategoryCounts(counts, includeEmpty: true);
          final entries = ordered.entries.toList();
          if (sortByName) {
            entries.sort((a, b) => a.key.compareTo(b.key));
          }
          // Categories that actually hold screenshots, used for the summary
          // line above the grid ("3 of 11 categories in use").
          final usedCategories = nonEmptyCategories(counts).length;
          // Every other list in the app pulls to refresh; the counts are a
          // FutureProvider that only re-reads on invalidate, so without this
          // the grid had no way to pick up a scan finished in the background.
          return RefreshIndicator(
            onRefresh: () async {
              try {
                final reloaded = ref.refresh(categoryCountsProvider.future);
                await reloaded;
              } catch (error, stack) {
                debugPrint(
                  '[Categories] Pull-to-refresh failed: $error\n$stack',
                );
              }
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      SBSpacing.lg,
                      SBSpacing.lg,
                      SBSpacing.lg,
                      SBSpacing.sm,
                    ),
                    child: Text(
                      '$totalScreenshots screenshot'
                      '${totalScreenshots == 1 ? '' : 's'} across '
                      '$usedCategories of ${entries.length} categories',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.sb.textSecondary,
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    SBSpacing.lg,
                    0,
                    SBSpacing.lg,
                    SBSpacing.lg,
                  ),
                  sliver: SliverLayoutBuilder(
                    builder: (context, constraints) {
                      // Two fixed columns left huge cards on tablets; size
                      // tiles from the same breakpoint bounds the library
                      // grid uses so both screens share one rhythm.
                      final gridDelegate = ScrollUtils.gridDelegateFor(
                        constraints.crossAxisExtent,
                        minTile: SBBreakpoints.categoryTileMin,
                        maxTile: SBBreakpoints.categoryTileMax,
                        aspectRatio: 1.3,
                        spacing: SBSpacing.md,
                      );
                      return SliverGrid.builder(
                        gridDelegate: gridDelegate,
                        itemCount: entries.length,
                        itemBuilder: (context, index) {
                          final name = entries[index].key;
                          final count = entries[index].value;
                          final style = screenshotCategoryStyle(name);
                          return _CategoryCard(
                            name: name,
                            icon: style.icon,
                            color: style.color,
                            count: count,
                            share: categoryShare(counts, name),
                            // An empty canonical bucket has no screenshots to
                            // show; opening it used to land on an empty list
                            // with no way back except the app bar.
                            onTap: count > 0
                                ? () => context.push(AppRoutes.category(name))
                                : null,
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final String name;
  final IconData icon;
  final Color color;
  final int count;

  /// Fraction of the whole library in this category (0..1).
  final double share;

  /// Opens the category listing; null for an empty bucket, which is shown
  /// dimmed and non-interactive.
  final VoidCallback? onTap;

  const _CategoryCard({
    required this.name,
    required this.icon,
    required this.color,
    required this.count,
    required this.share,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEmpty = count == 0;
    return SbCard(
      padding: const EdgeInsets.all(SBSpacing.lg),
      semanticLabel: isEmpty
          ? '$name, no screenshots yet'
          : '$name, $count screenshot${count == 1 ? '' : 's'}, '
                '${(share * 100).round()} percent of the library',
      semanticButton: !isEmpty,
      onTap: onTap,
      child: Opacity(
        opacity: isEmpty ? 0.6 : 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(SBSpacing.sm),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(SBRadius.md),
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            // No fixed spacer here: spaceBetween already separates the two
            // blocks, and adding one on top meant that on a 400dp-wide phone the
            // icon block plus the two text lines exceeded the tile height
            // (childAspectRatio 1.3) and overflowed every card by ~3px.
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    // The tile has a fixed height, so a wrapping label pushed
                    // the count out of the card entirely.
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: SBSpacing.xxs),
                  Text(
                    '$count screenshot${count == 1 ? '' : 's'}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: context.sb.textSecondary,
                    ),
                  ),
                  const SizedBox(height: SBSpacing.xs),
                  // Thin share bar: makes the relative size of each bucket
                  // readable at a glance without a separate chart screen.
                  // Wrapped in Flexible because the tile height is fixed by
                  // childAspectRatio; an unconstrained bar overflowed the card
                  // by ~2px on narrow phones.
                  Flexible(
                    child: Semantics(
                      label:
                          '$name share, ${(share * 100).round()} percent of the '
                          'library',
                      excludeSemantics: true,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(SBRadius.full),
                        child: LinearProgressIndicator(
                          value: share,
                          minHeight: 3,
                          backgroundColor: color.withValues(alpha: 0.12),
                          valueColor: AlwaysStoppedAnimation<Color>(color),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
