import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import '../../categories/providers/category_provider.dart';
import '../models/screenshot_item.dart';
import '../providers/screenshot_provider.dart';
import '../widgets/connectivity_banner.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/context_extensions.dart';
import '../../../core/utils/file_extensions.dart';
import '../../../core/utils/scroll_utils.dart';
import '../../settings/providers/settings_provider.dart';
import '../../../core/design/tokens.dart';
import '../../../core/components/sb_card.dart';
import '../../../core/theme/category_style.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/sb_file_image.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';

/// Browse, filter and scan the screenshot library.
///
/// Async states render through the shared widget family (LoadingWidget /
/// AppErrorWidget with a wired retry / EmptyStateWidget), and the category
/// filter chips are fed from [categoryCountsProvider], whose counts come
/// from the repository's screenshot table.
class ScreenshotListScreen extends ConsumerStatefulWidget {
  const ScreenshotListScreen({super.key});

  @override
  ConsumerState<ScreenshotListScreen> createState() =>
      _ScreenshotListScreenState();
}

class _ScreenshotListScreenState extends ConsumerState<ScreenshotListScreen> {
  static const String _allLabel = 'All';

  /// Longest edge (physical px) a tile is decoded at. Screenshots are
  /// full-resolution bitmaps; decoding them at native size for a ~160px tile
  /// multiplies memory by 5-10x per row and storms the rasterizer once the
  /// library grows past a few hundred items. ResizeImage bounds the decode.
  static const int _tileDecodeWidth = 512;

  /// Selected chip label, or null when unfiltered.
  String? _selectedCategory;

  /// Grid ordering, persisted in settings so it survives a restart.
  ScreenshotSortOrder get _sortOrder {
    final saved = ref.watch(settingsProvider).screenshotSort;
    return ScreenshotSortOrder.values.firstWhere(
      (order) => order.name == saved,
      orElse: () => ScreenshotSortOrder.newest,
    );
  }

  /// OCR status filter, applied alongside the category chip.
  ScreenshotStatusFilter _statusFilter = ScreenshotStatusFilter.all;

  /// Denser three/four-column grid; off by default for readability.
  bool _compactGrid = false;

  /// The `/screenshots?status=pending` deep link is applied once, before the
  /// first build, so a tap on the home "Unprocessed" stat lands on the right
  /// subset without adding a second filter provider.
  bool _statusFromRouteApplied = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_statusFromRouteApplied) return;
    _statusFromRouteApplied = true;
    // Plain MaterialApp harnesses (and previews) have no router; only read
    // the query when one is actually mounted.
    if (GoRouter.maybeOf(context) == null) return;
    _statusFilter = switch (GoRouterState.of(
      context,
    ).uri.queryParameters['status']) {
      'pending' => ScreenshotStatusFilter.pending,
      'processed' => ScreenshotStatusFilter.processed,
      _ => ScreenshotStatusFilter.all,
    };
  }

  /// Ids selected for bulk actions; empty means normal browse mode.
  final Set<int> _selectedIds = <int>{};

  bool get _isSelecting => _selectedIds.isNotEmpty;

  /// Guards against a double tap on Delete stacking two confirmation
  /// dialogs (the viewer and detail screens carry the same guard).
  bool _bulkDeleteRequested = false;

  /// Prevents a double tap on Share from opening two platform share sheets
  /// for the same selection.
  bool _bulkShareRequested = false;

  void _selectCategory(String? category) {
    if (category == _selectedCategory) return;
    setState(() {
      _selectedCategory = category;
      // Hidden rows must not stay selected behind a filter the user just
      // changed; bulk actions should only ever touch what is on screen.
      _selectedIds.clear();
    });
  }

  void _selectStatusFilter(ScreenshotStatusFilter filter) {
    if (filter == _statusFilter) return;
    setState(() {
      _statusFilter = filter;
      _selectedIds.clear();
    });
  }

  void _clearFilters() {
    setState(() {
      _selectedCategory = null;
      _statusFilter = ScreenshotStatusFilter.all;
      _selectedIds.clear();
    });
  }

  void _toggleSelection(int id) {
    HapticFeedback.selectionClick();
    setState(() {
      if (!_selectedIds.add(id)) _selectedIds.remove(id);
    });
  }

  void _exitSelection() {
    if (_selectedIds.isEmpty) return;
    setState(_selectedIds.clear);
  }

  void _toggleSelectAll(List<ScreenshotItem> visible) {
    setState(() {
      if (_selectedIds.length == visible.length) {
        _selectedIds.clear();
      } else {
        _selectedIds
          ..clear()
          ..addAll(visible.map((item) => item.id));
      }
    });
  }

  Future<void> _shareSelected() async {
    if (_bulkShareRequested) return;
    final selected = ref
        .read(screenshotListProvider)
        .valueOrNull
        ?.where((item) => _selectedIds.contains(item.id))
        .toList(growable: false);
    if (selected == null || selected.isEmpty) return;
    _bulkShareRequested = true;
    try {
      await Share.shareXFiles([
        for (final item in selected) XFile(item.filePath),
      ], subject: 'Screenshot Brain screenshots');
    } catch (error, stack) {
      // A file can disappear between selection and the share sheet; the
      // plugin then throws, and without this the tap did nothing visible.
      debugPrint('[ScreenshotList] Bulk share failed: $error\n$stack');
      if (!mounted) return;
      context.showErrorSnack('Could not share the selected screenshots.');
    } finally {
      _bulkShareRequested = false;
    }
  }

  Future<void> _confirmBulkDelete() async {
    if (_bulkDeleteRequested) return;
    final ids = Set<int>.from(_selectedIds);
    if (ids.isEmpty) return;
    _bulkDeleteRequested = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          'Delete ${ids.length} screenshot${ids.length == 1 ? '' : 's'}?',
        ),
        content: const Text(
          'This also removes any expenses extracted from these screenshots.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('confirmBulkDelete'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              'Delete',
              style: TextStyle(
                color: Theme.of(dialogContext).colorScheme.error,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      _bulkDeleteRequested = false;
      return;
    }
    if (!mounted) {
      _bulkDeleteRequested = false;
      return;
    }
    try {
      await ref.read(deleteScreenshotsProvider(ids).future);
      _bulkDeleteRequested = false;
      if (!mounted) return;
      setState(_selectedIds.clear);
      context.showSnack(
        '${ids.length} screenshot${ids.length == 1 ? '' : 's'} deleted.',
      );
    } catch (error, stack) {
      _bulkDeleteRequested = false;
      ref.invalidate(deleteScreenshotsProvider(ids));
      debugPrint('[ScreenshotList] Bulk delete failed: $error\n$stack');
      if (!mounted) return;
      context.showErrorSnack(
        'Could not delete the selected screenshots.',
        onRetry: _confirmBulkDelete,
      );
    }
  }

  /// Rows matching the active chip, or every row when unfiltered.
  ///
  /// Both sides use [effectiveCategoryOf] so the chip badge and the grid
  /// agree on where uncategorized rows land.
  List<ScreenshotItem> _applyFilter(List<ScreenshotItem> all) {
    final selected = _selectedCategory;
    return all
        .where((s) {
          if (selected != null && effectiveCategoryOf(s.category) != selected) {
            return false;
          }
          return _statusFilter.matches(isProcessed: s.isProcessed);
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final screenshotsAsync = ref.watch(screenshotListProvider);
    final isScanning = ref.watch(scanningProvider);
    final categoryCounts = ref.watch(categoryCountsProvider);
    final loaded = screenshotsAsync.valueOrNull;
    final visible = loaded == null
        ? const <ScreenshotItem>[]
        : _applyFilter(loaded);
    final allVisibleSelected =
        visible.isNotEmpty && _selectedIds.length == visible.length;
    final selectedBytes = loaded == null
        ? 0
        : loaded.where((item) => _selectedIds.contains(item.id)).fold<int>(0, (
            sum,
            item,
          ) {
            // Negative stored sizes must not subtract from real bytes
            // and suppress a valid selection total.
            final size = item.fileSize;
            return sum + (size != null && size > 0 ? size : 0);
          });

    return PopScope(
      // While tiles are selected, back should cancel the selection rather
      // than pop the whole library route and silently drop it.
      canPop: !_isSelecting,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _exitSelection();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: _isSelecting
              ? IconButton(
                  key: const Key('exitScreenshotSelection'),
                  icon: const Icon(Icons.close_rounded),
                  tooltip: 'Cancel selection',
                  onPressed: _exitSelection,
                )
              : null,
          title: _isSelecting
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${_selectedIds.length} selected'),
                    if (selectedBytes > 0)
                      Text(
                        selectedBytes.toReadableFileSize(),
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                  ],
                )
              : Text(
                  _selectedCategory != null ||
                          _statusFilter != ScreenshotStatusFilter.all
                      ? 'Screenshots (${visible.length})'
                      : 'Screenshots',
                ),
          actions: _isSelecting
              ? [
                  IconButton(
                    key: const Key('selectAllScreenshots'),
                    icon: Icon(
                      allVisibleSelected
                          ? Icons.deselect_rounded
                          : Icons.select_all_rounded,
                    ),
                    tooltip: allVisibleSelected ? 'Deselect all' : 'Select all',
                    onPressed: visible.isEmpty
                        ? null
                        : () => _toggleSelectAll(visible),
                  ),
                  IconButton(
                    key: const Key('shareSelectedScreenshots'),
                    icon: const Icon(Icons.share_rounded),
                    tooltip: 'Share selected',
                    onPressed: _shareSelected,
                  ),
                  IconButton(
                    key: const Key('deleteSelectedScreenshots'),
                    icon: const Icon(Icons.delete_outline_rounded),
                    tooltip: 'Delete selected',
                    onPressed: _confirmBulkDelete,
                  ),
                ]
              : [
                  if (_selectedCategory != null ||
                      _statusFilter != ScreenshotStatusFilter.all)
                    IconButton(
                      key: const Key('clearScreenshotFilters'),
                      icon: const Icon(Icons.filter_alt_off_rounded),
                      tooltip: 'Clear filters',
                      onPressed: _clearFilters,
                    ),
                  IconButton(
                    icon: const Icon(Icons.search_rounded),
                    tooltip: 'Search screenshots',
                    onPressed: () => context.push(AppRoutes.search),
                  ),
                  IconButton(
                    key: const Key('toggleGridDensity'),
                    icon: Icon(
                      _compactGrid
                          ? Icons.view_comfy_rounded
                          : Icons.grid_view_rounded,
                    ),
                    tooltip: _compactGrid ? 'Comfortable grid' : 'Compact grid',
                    onPressed: () =>
                        setState(() => _compactGrid = !_compactGrid),
                  ),
                  PopupMenuButton<ScreenshotStatusFilter>(
                    key: const Key('screenshotStatusFilter'),
                    tooltip: 'Status: ${_statusFilter.label}',
                    icon: Icon(
                      Icons.filter_list_rounded,
                      color: _statusFilter == ScreenshotStatusFilter.all
                          ? null
                          : Theme.of(context).colorScheme.primary,
                    ),
                    onSelected: _selectStatusFilter,
                    itemBuilder: (context) {
                      // Counts respect the category chip but not the status
                      // filter itself, so the menu always shows how many rows
                      // each choice would leave.
                      final scoped = loaded == null
                          ? const <ScreenshotItem>[]
                          : loaded
                                .where(
                                  (s) =>
                                      _selectedCategory == null ||
                                      effectiveCategoryOf(s.category) ==
                                          _selectedCategory,
                                )
                                .toList(growable: false);
                      int countFor(ScreenshotStatusFilter filter) => scoped
                          .where(
                            (s) => filter.matches(isProcessed: s.isProcessed),
                          )
                          .length;
                      return [
                        for (final filter in ScreenshotStatusFilter.values)
                          CheckedPopupMenuItem<ScreenshotStatusFilter>(
                            value: filter,
                            checked: filter == _statusFilter,
                            child: Row(
                              children: [
                                Expanded(child: Text(filter.label)),
                                Text(
                                  '${countFor(filter)}',
                                  key: Key(
                                    'screenshotStatusCount_${filter.name}',
                                  ),
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                      ];
                    },
                  ),
                  PopupMenuButton<ScreenshotSortOrder>(
                    key: const Key('screenshotSortMenu'),
                    tooltip: 'Sort: ${_sortOrder.label}',
                    icon: const Icon(Icons.sort_rounded),
                    onSelected: (order) {
                      if (order != _sortOrder) {
                        ref
                            .read(settingsProvider.notifier)
                            .setScreenshotSort(order.name);
                      }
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
        ),
        floatingActionButton: _isSelecting
            ? null
            : FloatingActionButton.extended(
                tooltip: isScanning ? 'Scan in progress' : 'Scan screenshots',
                onPressed: isScanning
                    ? null
                    : () => ref.read(scanScreenshotsProvider.notifier).scan(),
                icon: isScanning
                    ? SizedBox(
                        width: SBSizes.iconMd,
                        height: SBSizes.iconMd,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Theme.of(context).colorScheme.onPrimary,
                        ),
                      )
                    : const Icon(
                        Icons.document_scanner_rounded,
                        size: SBSizes.iconMd,
                      ),
                label: Text(isScanning ? 'Scanning...' : 'Scan'),
              ),
        body: screenshotsAsync.when(
          loading: () => const LoadingWidget(
            message: 'Loading screenshots...',
            detail: 'Reading your library from local storage',
            icon: Icons.photo_library_outlined,
          ),
          // Previously this branch swallowed the failure behind a plain
          // message; now it surfaces through the shared error widget with a
          // retry that invalidates and re-runs the query.
          error: (error, stack) {
            // Technical detail stays in the logs (repo-wide debugPrint pattern);
            // the user sees a short, actionable sentence instead of a dump.
            debugPrint(
              '[ScreenshotList] Could not load screenshots: $error\n$stack',
            );
            return AppErrorWidget(
              title: 'Could not load screenshots',
              message: "We couldn't load your screenshots. Please try again.",
              retryLabel: 'Try again',
              onRetry: () => ref.invalidate(screenshotListProvider),
            );
          },
          data: (screenshots) {
            // The chip badges come from categoryCountsProvider, which buckets
            // uncategorized rows (category == null) into `Other`. Filtering on
            // categoryDisplay ('Uncategorized') instead made the 'Other' badge
            // promise rows its grid then dropped, so both sides use the same
            // effectiveCategoryOf bucketing.
            final filtered = _applyFilter(screenshots);
            // Sorting happens after filtering so the chip row and the grid
            // always show the same subset; the sort menu only changes order.
            final sorted = sortScreenshotItems(filtered, _sortOrder);

            return Column(
              children: [
                const ConnectivityBanner(),
                _CategoryFilterBar(
                  categoryCounts: categoryCounts,
                  selectedCategory: _selectedCategory,
                  totalLabel: _allLabel,
                  onSelected: _selectCategory,
                ),
                Expanded(child: _buildBody(context, screenshots, sorted)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    List<ScreenshotItem> all,
    List<ScreenshotItem> filtered,
  ) {
    if (filtered.isEmpty) {
      final selected = _selectedCategory;
      if (selected != null && all.isNotEmpty) {
        return EmptyStateWidget(
          icon: Icons.filter_alt_off_outlined,
          title: 'No $selected screenshots',
          subtitle:
              'No screenshots are filed under "$selected" yet. Clear the '
              'filters to see everything, or scan for new captures.',
          actionLabel: 'Clear filters',
          onAction: _clearFilters,
          secondaryActionLabel: 'Scan now',
          onSecondaryAction: () =>
              ref.read(scanScreenshotsProvider.notifier).scan(),
        );
      }
      if (_statusFilter != ScreenshotStatusFilter.all && all.isNotEmpty) {
        final pending = _statusFilter == ScreenshotStatusFilter.pending;
        return EmptyStateWidget(
          icon: Icons.filter_alt_off_outlined,
          title: 'No ${pending ? 'pending' : 'processed'} screenshots',
          subtitle: pending
              ? 'Every screenshot in your library has already been processed.'
              : 'No screenshots have finished processing yet.',
          actionLabel: 'Clear filters',
          onAction: _clearFilters,
        );
      }
      return EmptyStateWidget(
        icon: Icons.photo_library_outlined,
        title: 'No Screenshots Yet',
        subtitle:
            'Tap Scan to find and organize your screenshots. Everything stays '
            'on this device until you choose to share it.',
        actionLabel: 'Scan Now',
        onAction: () => ref.read(scanScreenshotsProvider.notifier).scan(),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(screenshotListProvider);
        ref.invalidate(categoryCountsProvider);
        // Await only to keep the material spinner until the reload settles;
        // a failure must NOT escape this callback — RefreshIndicator would
        // leave its spinner hanging on an unhandled error. The reload's
        // AsyncError state is what renders the failure, via the when() below.
        try {
          await ref.read(screenshotListProvider.future);
        } catch (error, stack) {
          // Swallowed on purpose (see above), but never silently: without
          // this line a refresh that keeps failing leaves no trace at all.
          debugPrint('[ScreenshotList] Refresh failed: $error\n$stack');
        }
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Fixed two columns stretched a ~500dp tile on tablets and left
          // too little room on 320dp phones; the shared delegate keeps tile
          // width inside the library bounds at every viewport.
          final gridDelegate = ScrollUtils.gridDelegateFor(
            constraints.maxWidth - SBSpacing.lg * 2,
            minTile: _compactGrid ? 96 : SBBreakpoints.libraryTileMin,
            maxTile: _compactGrid ? 132 : SBBreakpoints.libraryTileMax,
            aspectRatio: _compactGrid ? 0.82 : 0.72,
            spacing: SBSpacing.md,
          );
          return GridView.builder(
            padding: const EdgeInsets.all(SBSpacing.lg),
            gridDelegate: gridDelegate,
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              final screenshot = filtered[index];
              // Color by the same bucket the filter chips use; styling the
              // raw display label gave an unknown category a different dot
              // colour than the chip that selected it.
              final bucket = effectiveCategoryOf(screenshot.category);
              final catColor = screenshotCategoryStyle(bucket).color;
              final isSelected = _selectedIds.contains(screenshot.id);
              return SbCard(
                key: ValueKey('screenshotTile_${screenshot.id}'),
                padding: EdgeInsets.zero,
                semanticLabel:
                    '${screenshot.categoryDisplay} screenshot, '
                    '${screenshot.dateDisplay}'
                    '${screenshot.fileSize != null ? ', ${screenshot.fileSize!.toReadableFileSize()}' : ''}'
                    '${screenshot.hasExtractedText ? ', contains text' : ''}'
                    '${screenshot.isProcessed ? ', processed' : ', pending OCR'}'
                    '${isSelected ? ', selected' : ''}',
                onTap: () {
                  if (_isSelecting) {
                    _toggleSelection(screenshot.id);
                    return;
                  }
                  context.push(
                    AppRoutes.screenshotDetail(screenshot.id.toString()),
                  );
                },
                onLongPress: () {
                  if (_isSelecting) {
                    _toggleSelection(screenshot.id);
                  } else {
                    HapticFeedback.mediumImpact();
                    setState(() => _selectedIds.add(screenshot.id));
                  }
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(SBRadius.xl),
                        ),
                        // SbFileImage keeps the decode bounded (a native
                        // capture would cost 5-10x the memory for this tile)
                        // and fades the frame in over a skeleton instead of
                        // leaving a blank hole while the grid scrolls.
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            SbFileImage(
                              path: screenshot.filePath,
                              decodeWidth: _tileDecodeWidth,
                              width: double.infinity,
                              errorBuilder: (_, _, _) => Semantics(
                                label: 'Preview unavailable',
                                image: true,
                                child: Container(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.surfaceContainerHighest,
                                  child: const Icon(
                                    Icons.broken_image_rounded,
                                    size: 48,
                                  ),
                                ),
                              ),
                            ),
                            if (!screenshot.isProcessed)
                              Positioned(
                                top: SBSpacing.sm,
                                left: SBSpacing.sm,
                                child: IgnorePointer(
                                  child: Semantics(
                                    label: 'Pending OCR',
                                    child: Container(
                                      key: Key('pendingBadge_${screenshot.id}'),
                                      padding: const EdgeInsets.all(
                                        SBSpacing.xxs,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.tertiary,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.hourglass_empty_rounded,
                                        size: SBSizes.iconSm,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onTertiary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            if (isSelected)
                              Positioned(
                                top: SBSpacing.sm,
                                right: SBSpacing.sm,
                                child: IgnorePointer(
                                  child: Semantics(
                                    label: 'Selected',
                                    child: Container(
                                      padding: const EdgeInsets.all(
                                        SBSpacing.xxs,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.primary,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.check_rounded,
                                        size: SBSizes.iconSm,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(SBSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: catColor,
                                  borderRadius: BorderRadius.circular(
                                    SBRadius.full,
                                  ),
                                ),
                              ),
                              const SizedBox(width: SBSpacing.xs),
                              Expanded(
                                child: Text(
                                  screenshot.categoryDisplay,
                                  maxLines: 1,
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(color: catColor),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: SBSpacing.xxs),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  screenshot.dateDisplay,
                                  style: Theme.of(context).textTheme.bodySmall,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (screenshot.isExpense)
                                Icon(
                                  Icons.currency_rupee_rounded,
                                  size: SBSizes.iconSm,
                                  color: Theme.of(context).colorScheme.tertiary,
                                ),
                              if (screenshot.hasExtractedText)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    left: SBSpacing.xxs,
                                  ),
                                  child: Icon(
                                    Icons.text_snippet_outlined,
                                    size: SBSizes.iconSm,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// Horizontal chip bar fed by repository category counts. Rendered only when
/// counts are available; a failed counts query degrades to no filter bar
/// rather than hiding the whole library behind an error.
class _CategoryFilterBar extends StatelessWidget {
  final AsyncValue<Map<String, int>> categoryCounts;
  final String? selectedCategory;
  final String totalLabel;
  final ValueChanged<String?> onSelected;

  const _CategoryFilterBar({
    required this.categoryCounts,
    required this.selectedCategory,
    required this.totalLabel,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final counts = categoryCounts.valueOrNull;
    if (counts == null || counts.isEmpty) return const SizedBox.shrink();

    // Same ordering the Categories grid uses (count desc, then the canonical
    // vocabulary, then alphabetical); a plain sort() put the chips in a
    // different order from the cards the user had just tapped.
    final labels = orderCategoryCounts(counts).keys.toList();
    return SizedBox(
      key: const Key('categoryFilterChips'),
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: SBSpacing.lg),
        itemCount: labels.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: SBSpacing.sm),
        itemBuilder: (context, index) {
          if (index == 0) {
            final total = counts.values.fold<int>(0, (sum, c) => sum + c);
            return FilterChip(
              key: const Key('categoryFilterAll'),
              label: Text('$totalLabel ($total)'),
              selected: selectedCategory == null,
              onSelected: (_) => onSelected(null),
            );
          }
          final label = labels[index - 1];
          final count = counts[label] ?? 0;
          return FilterChip(
            label: Text('$label ($count)'),
            selected: selectedCategory == label,
            onSelected: (picked) => onSelected(picked ? label : null),
          );
        },
      ),
    );
  }
}
