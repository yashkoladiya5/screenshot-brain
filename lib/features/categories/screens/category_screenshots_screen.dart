import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/category_provider.dart';
import '../../screenshots/models/screenshot_item.dart';
import '../../screenshots/providers/screenshot_provider.dart';
import '../../../core/router/app_router.dart';
import '../../../shared/models/screenshot_model.dart';
import '../../../core/design/tokens.dart';
import '../../../core/utils/date_extensions.dart';
import '../../../core/utils/scroll_utils.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/sb_file_image.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../core/theme/category_style.dart';
import '../../../core/theme/theme_extensions.dart';

/// One category's screenshot grid: the category name styled with its color
/// dot and item-count badge in the app bar, with a search-in-category
/// action, an OCR status filter menu, a sort menu and a clear-filter button
/// that appears while a filter is active.
///
/// The grid derives its column count from the screen width (so phones and
/// landscape both get well-sized tiles), decodes thumbnails at a capped
/// resolution so long lists stay cheap, and pulls to refresh by invalidating
/// the category provider. Loading, error (with retry), filtered-empty and
/// empty states are rendered with the app's shared widgets.
class CategoryScreenshotsScreen extends ConsumerStatefulWidget {
  /// The category whose screenshots are listed.
  final String categoryName;

  /// Longest edge (physical px) a grid thumbnail is decoded at. Three columns
  /// of ~110dp tiles need ~330px on a 3x phone; decoding every capture at
  /// native resolution costs several times that per tile, and the grid builds
  /// a tile per visible row as the user scrolls.
  static const int _thumbDecodeWidth = 384;

  const CategoryScreenshotsScreen({super.key, required this.categoryName});

  @override
  ConsumerState<CategoryScreenshotsScreen> createState() =>
      _CategoryScreenshotsScreenState();
}

class _CategoryScreenshotsScreenState
    extends ConsumerState<CategoryScreenshotsScreen> {
  /// Same default the repository returns, so the first paint does not shuffle.
  ScreenshotSortOrder _sortOrder = ScreenshotSortOrder.newest;

  /// OCR status filter, shared with the main library.
  ScreenshotStatusFilter _statusFilter = ScreenshotStatusFilter.all;

  @override
  Widget build(BuildContext context) {
    final categoryName = widget.categoryName;
    final screenshotsAsync = ref.watch(
      screenshotsByCategoryProvider(categoryName),
    );
    final style = screenshotCategoryStyle(categoryName);
    final catColor = style.color;

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (_statusFilter != ScreenshotStatusFilter.all)
            IconButton(
              key: const Key('clearCategoryFilters'),
              tooltip: 'Clear filter',
              icon: const Icon(Icons.filter_alt_off_rounded),
              onPressed: () =>
                  setState(() => _statusFilter = ScreenshotStatusFilter.all),
            ),
          IconButton(
            key: const Key('searchInCategory'),
            tooltip: 'Search in $categoryName',
            icon: const Icon(Icons.search_rounded),
            // Scope the search to this category. Passing the category name
            // as the query searched the whole library for the category label
            // instead of searching inside the category.
            onPressed: () => context.push(
              '${AppRoutes.search}?category='
              '${Uri.encodeQueryComponent(categoryName)}',
            ),
          ),
          PopupMenuButton<ScreenshotStatusFilter>(
            key: const Key('categoryStatusFilter'),
            tooltip: 'Status: ${_statusFilter.label}',
            icon: Icon(
              Icons.filter_list_rounded,
              color: _statusFilter == ScreenshotStatusFilter.all
                  ? null
                  : Theme.of(context).colorScheme.primary,
            ),
            onSelected: (filter) {
              if (filter != _statusFilter) {
                setState(() => _statusFilter = filter);
              }
            },
            itemBuilder: (context) => [
              for (final filter in ScreenshotStatusFilter.values)
                CheckedPopupMenuItem<ScreenshotStatusFilter>(
                  value: filter,
                  checked: filter == _statusFilter,
                  child: Text(filter.label),
                ),
            ],
          ),
          PopupMenuButton<ScreenshotSortOrder>(
            key: const Key('categorySortMenu'),
            tooltip: 'Sort: ${_sortOrder.label}',
            icon: const Icon(Icons.sort_rounded),
            onSelected: (order) {
              if (order != _sortOrder) setState(() => _sortOrder = order);
            },
            itemBuilder: (context) => [
              for (final order in ScreenshotSortOrder.values)
                CheckedPopupMenuItem<ScreenshotSortOrder>(
                  value: order,
                  checked: order == _sortOrder,
                  child: Text(order.label),
                ),
            ],
          ),
        ],
        title: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: catColor,
                borderRadius: BorderRadius.circular(SBRadius.full),
              ),
            ),
            const SizedBox(width: SBSpacing.sm),
            // AppBar bounds the title as a whole, not this Row's children: an
            // OCR'd category label longer than the screen overflowed the Row
            // and clipped the dot instead of the name.
            Expanded(
              child: Text(
                categoryName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            // Count badge: the grid itself gives no sense of how many items
            // the category holds until the user scrolls to the end.
            screenshotsAsync.maybeWhen(
              data: (items) {
                final pending = items.where((m) => !m.isProcessed).length;
                return Padding(
                  padding: const EdgeInsets.only(left: SBSpacing.sm),
                  child: Semantics(
                    label:
                        '${items.length} '
                        'screenshot${items.length == 1 ? '' : 's'}'
                        '${pending > 0 ? ', $pending pending' : ''}',
                    excludeSemantics: true,
                    child: Text(
                      pending > 0
                          ? '${items.length} · $pending pending'
                          : '${items.length}',
                      key: const Key('categoryCountBadge'),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: context.sb.textSecondary,
                      ),
                    ),
                  ),
                );
              },
              orElse: () => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
      body: screenshotsAsync.when(
        loading: () => LoadingWidget(
          detail: 'Finding screenshots in this category',
          message: 'Loading $categoryName screenshots...',
          icon: style.icon,
        ),
        error: (error, stack) {
          // Technical detail stays in the logs (repo-wide debugPrint pattern);
          // the user sees a short, actionable sentence instead of a dump.
          debugPrint(
            '[CategoryScreenshots] Could not load $categoryName screenshots: '
            '$error\n$stack',
          );
          return AppErrorWidget(
            title: 'Could not load screenshots',
            message:
                "We couldn't load the screenshots in this category. "
                'Please try again.',
            icon: Icons.photo_library_outlined,
            onRetry: () =>
                ref.invalidate(screenshotsByCategoryProvider(categoryName)),
          );
        },
        data: (screenshots) {
          final statusFiltered = screenshots
              .where(
                (model) =>
                    _statusFilter.matches(isProcessed: model.isProcessed),
              )
              .toList(growable: false);
          final sorted = sortByScreenshotOrder<ScreenshotModel>(
            statusFiltered,
            _sortOrder,
            createdAt: (model) => model.createdAt,
            id: (model) => model.id,
            fileSize: (model) => model.fileSize ?? 0,
          );
          if (sorted.isEmpty) {
            if (screenshots.isNotEmpty &&
                _statusFilter != ScreenshotStatusFilter.all) {
              final pending = _statusFilter == ScreenshotStatusFilter.pending;
              return EmptyStateWidget(
                icon: Icons.filter_alt_off_outlined,
                title:
                    'No ${pending ? 'pending' : 'processed'} '
                    '$categoryName screenshots',
                subtitle: pending
                    ? 'Every $categoryName screenshot has already been '
                          'processed.'
                    : 'No $categoryName screenshots have finished '
                          'processing yet.',
                actionLabel: 'Clear filter',
                onAction: () =>
                    setState(() => _statusFilter = ScreenshotStatusFilter.all),
              );
            }
            return EmptyStateWidget(
              icon: style.icon,
              title: 'No $categoryName Screenshots',
              subtitle:
                  'Screenshots that look like $categoryName will be grouped '
                  'here after a scan',
              actionLabel: 'Scan Now',
              onAction: () => ref.read(scanScreenshotsProvider.notifier).scan(),
            );
          }
          // Same gap the categories grid had: this list is a FutureProvider
          // that only re-reads on invalidate, and nothing here could trigger
          // one, so a scan finishing in the background stayed invisible.
          return RefreshIndicator(
            onRefresh: () async {
              try {
                final reloaded = ref.refresh(
                  screenshotsByCategoryProvider(categoryName).future,
                );
                await reloaded;
              } catch (error, stack) {
                debugPrint(
                  '[CategoryScreenshots] Pull-to-refresh failed: $error\n$stack',
                );
              }
            },
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Three fixed columns crushed thumbnails on a 320dp phone
                // and left them oversized in landscape; derive the column
                // count from the same tile bounds as the other grids.
                final gridDelegate = ScrollUtils.gridDelegateFor(
                  constraints.maxWidth - SBSpacing.sm * 2,
                  minTile: 96,
                  maxTile: 150,
                  aspectRatio: 0.72,
                  spacing: SBSpacing.xs,
                );
                return GridView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(SBSpacing.sm),
                  gridDelegate: gridDelegate,
                  itemCount: sorted.length,
                  itemBuilder: (context, index) {
                    final screenshot = sorted[index];
                    void open() => context.push(
                      AppRoutes.viewer(
                        screenshot.id.toString(),
                        category: categoryName,
                      ),
                    );
                    return Semantics(
                      button: true,
                      label:
                          '$categoryName screenshot from '
                          '${screenshot.createdAt.formatted}',
                      // The label replaces the image subtree, and the tap
                      // action must live on this node: the previous button
                      // role had no action of its own.
                      onTap: open,
                      excludeSemantics: true,
                      child: GestureDetector(
                        onTap: open,
                        child: Hero(
                          tag: 'screenshot_${screenshot.id}',
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(SBRadius.sm),
                            // Same bounded decode the screenshot grid uses,
                            // now with a skeleton + fade instead of a blank
                            // tile while the capture decodes.
                            child: SbFileImage(
                              path: screenshot.filePath,
                              decodeWidth:
                                  CategoryScreenshotsScreen._thumbDecodeWidth,
                              errorBuilder: (_, _, _) => Container(
                                color: Theme.of(
                                  context,
                                ).colorScheme.surfaceContainerHighest,
                                alignment: Alignment.center,
                                child: Icon(
                                  Icons.broken_image_rounded,
                                  size: 24,
                                  color: context.sb.textTertiary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }
}
