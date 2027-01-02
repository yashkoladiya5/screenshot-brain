import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../screenshots/models/screenshot_item.dart';
import '../providers/search_provider.dart';
import '../../categories/providers/category_provider.dart';
import '../../../shared/models/screenshot_model.dart';
import '../../../core/router/app_router.dart';
import '../../../core/design/tokens.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/sb_file_image.dart';
import '../../../core/widgets/error_widget.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../core/components/sb_card.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/theme/category_style.dart';
import '../../../core/utils/date_extensions.dart';

/// The search screen: a focused search field over either recent-search
/// suggestions (when the query is empty) or the matching screenshots.
///
/// The query lives in a Riverpod provider so it survives navigation; an
/// [initialQuery] from a deep link seeds both the field and the provider
/// (and is recorded in recent searches) after the first frame, and the
/// field otherwise restores whatever query is still in the provider. Results
/// can be narrowed by category chips and an OCR status filter and ordered by
/// the sort control, with dedicated loading, error and empty states and
/// pull-to-refresh.
class SearchScreen extends ConsumerStatefulWidget {
  /// Optional query supplied by a deep link (`/search?q=Bills`).
  final String? initialQuery;

  /// Optional category scope (`/search?category=Bills`). When set, only
  /// screenshots in that category are returned, so "search in category"
  /// no longer searches the whole library for the category's own name.
  final String? initialCategory;

  const SearchScreen({super.key, this.initialQuery, this.initialCategory});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _searchController = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    final scope = widget.initialCategory?.trim();
    if (scope != null && scope.isNotEmpty) _scopedCategory = scope;
    final initial = widget.initialQuery?.trim();
    if (initial != null && initial.isNotEmpty) {
      // A deep link is a deliberate search: seed the field immediately, but
      // touch the providers after the frame because Riverpod forbids
      // modifying them during initState.
      _searchController.text = initial;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(searchQueryProvider.notifier).state = initial;
        ref.read(recentSearchesProvider.notifier).record(initial);
      });
    } else {
      // The query lives in a global provider and survives navigation; a
      // fresh (empty) text field above still-visible results would desync
      // the UI, so seed the controller with the current query.
      _searchController.text = ref.read(searchQueryProvider);
    }
    // Focus after the route transition settles so the keyboard opens against
    // the final layout instead of fighting the push animation.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  /// Category selected from the result chips, or null for all results.
  String? _resultCategory;

  /// Optional category scope applied on top of every query. Kept separate
  /// from [_resultCategory] so typing does not wipe the scope the user
  /// entered the screen with.
  String? _scopedCategory;

  /// OCR status filter for the result list.
  ScreenshotStatusFilter _resultStatus = ScreenshotStatusFilter.all;

  /// Result ordering; the repository already returns newest-first.
  ScreenshotSortOrder _resultSort = ScreenshotSortOrder.newest;

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// Pushes [query] into both the field and the shared provider, keeping the
  /// caret at the end so the keyboard continues editing instead of inserting
  /// before the text.
  void _applyQuery(String query) {
    if (_resultCategory != null ||
        _resultStatus != ScreenshotStatusFilter.all) {
      setState(() {
        _resultCategory = null;
        _resultStatus = ScreenshotStatusFilter.all;
      });
    }
    _searchController.text = query;
    _searchController.selection = TextSelection.collapsed(offset: query.length);
    ref.read(searchQueryProvider.notifier).state = query;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sb = context.sb;
    final rawQuery = ref.watch(searchQueryProvider);
    // The provider normalizes before matching and keeps the last results for
    // a query that normalizes to empty, so the view branch must use the
    // normalized value too: whitespace-only input used to resurrect the
    // previous query's result list instead of showing the suggestions.
    final query = normalizeSearchQuery(rawQuery);
    final resultsAsync = ref.watch(searchResultsProvider);
    final suggestions = ref.watch(searchSuggestionsProvider);
    final recentSearches = ref.watch(recentSearchesProvider);
    // Narrow the chip row to what the user has typed so far; the full list
    // stays available when the field is empty.
    final visibleSuggestions = filterSuggestions(rawQuery, suggestions);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SBSpacing.lg,
                SBSpacing.lg,
                SBSpacing.lg,
                SBSpacing.md,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: sb.elevated,
                        borderRadius: BorderRadius.circular(SBRadius.lg),
                        border: Border.all(color: sb.borderLight),
                      ),
                      child: TextField(
                        key: const Key('searchInput'),
                        controller: _searchController,
                        focusNode: _focusNode,
                        autofocus: true,
                        decoration: InputDecoration(
                          hintText: 'Search screenshots...',
                          border: InputBorder.none,
                          filled: false,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: SBSpacing.lg,
                            vertical: SBSpacing.md,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: sb.textTertiary,
                            size: SBSizes.iconMd,
                          ),
                          // Seeded from the raw field text, not the
                          // normalized query: spaces-only text still needs
                          // the one-tap clear affordance.
                          suffixIcon: rawQuery.isNotEmpty
                              ? IconButton(
                                  key: const Key('searchClearButton'),
                                  icon: Icon(
                                    Icons.close_rounded,
                                    color: sb.textTertiary,
                                    size: SBSizes.iconMd,
                                  ),
                                  tooltip: 'Clear search',
                                  onPressed: () {
                                    _searchController.clear();
                                    ref
                                            .read(searchQueryProvider.notifier)
                                            .state =
                                        '';
                                  },
                                )
                              : null,
                        ),
                        style: theme.textTheme.bodyLarge,
                        textInputAction: TextInputAction.search,
                        // OCR queries are often product codes and bank names;
                        // the keyboard's autocorrect rewrote them mid-search.
                        autocorrect: false,
                        enableSuggestions: false,
                        onTapOutside: (_) => _focusNode.unfocus(),
                        onSubmitted: (value) {
                          // A submitted query is deliberate; keep it for the
                          // next visit even if the user backs out without
                          // opening a result.
                          ref
                              .read(recentSearchesProvider.notifier)
                              .record(value);
                          _focusNode.unfocus();
                        },
                        onChanged: (value) {
                          // A new query invalidates the old result-category
                          // filter; keeping it could hide every new hit.
                          if (_resultCategory != null ||
                              _resultStatus != ScreenshotStatusFilter.all) {
                            setState(() {
                              _resultCategory = null;
                              _resultStatus = ScreenshotStatusFilter.all;
                            });
                          }
                          ref.read(searchQueryProvider.notifier).state = value;
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: SBSpacing.sm),
                  TextButton(
                    // A deep-linked search screen has no stack to pop; the
                    // router helper falls back to home instead of throwing.
                    onPressed: () => AppRouter.popOrGoHome(context),
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ),

            Expanded(
              child: query.isEmpty
                  ? _buildSuggestions(
                      theme,
                      sb,
                      visibleSuggestions,
                      recentSearches,
                    )
                  : _buildResults(theme, sb, resultsAsync, query),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestions(
    ThemeData theme,
    ScreenshotBrainThemeExtension sb,
    List<String> suggestions,
    List<String> recentSearches,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        SBSpacing.lg,
        0,
        SBSpacing.lg,
        SBSpacing.xxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (recentSearches.isNotEmpty) ...[
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Recent searches',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: sb.textSecondary,
                      ),
                    ),
                  ),
                ),
                TextButton(
                  key: const Key('clearRecentSearches'),
                  onPressed: () =>
                      ref.read(recentSearchesProvider.notifier).clear(),
                  child: const Text('Clear'),
                ),
              ],
            ),
            const SizedBox(height: SBSpacing.sm),
            Wrap(
              spacing: SBSpacing.sm,
              runSpacing: SBSpacing.sm,
              children: [
                for (final query in recentSearches)
                  InputChip(
                    key: Key('recentSearch_$query'),
                    avatar: Icon(
                      Icons.history_rounded,
                      size: SBSizes.iconSm,
                      color: sb.textTertiary,
                    ),
                    label: Text(query),
                    deleteIcon: Tooltip(
                      message: 'Remove recent search',
                      child: Icon(
                        Icons.close_rounded,
                        key: Key('removeRecentSearch_$query'),
                        size: SBSizes.iconSm,
                      ),
                    ),
                    onDeleted: () =>
                        ref.read(recentSearchesProvider.notifier).remove(query),
                    onPressed: () {
                      // Re-recording moves the tapped query to the front.
                      ref.read(recentSearchesProvider.notifier).record(query);
                      _applyQuery(query);
                    },
                  ),
              ],
            ),
            const SizedBox(height: SBSpacing.lg),
          ],
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    'Suggestions',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: sb.textSecondary,
                    ),
                  ),
                ),
              ),
              if (suggestions.isEmpty)
                Text(
                  'No matches',
                  key: const Key('searchNoSuggestions'),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: sb.textTertiary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: SBSpacing.md),
          Wrap(
            spacing: SBSpacing.sm,
            runSpacing: SBSpacing.sm,
            children: suggestions.map((suggestion) {
              return ActionChip(
                key: Key('searchSuggestion_$suggestion'),
                label: Text(suggestion),
                onPressed: () {
                  ref.read(recentSearchesProvider.notifier).record(suggestion);
                  _applyQuery(suggestion);
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildResults(
    ThemeData theme,
    ScreenshotBrainThemeExtension sb,
    AsyncValue<List<ScreenshotModel>> resultsAsync,
    String query,
  ) {
    return resultsAsync.when(
      loading: () => const LoadingWidget(
        message: 'Searching...',
        icon: Icons.search_rounded,
      ),
      error: (error, stack) {
        // Technical detail stays in the logs (repo-wide debugPrint pattern);
        // a raw `error.toString()` suffix here both leaked internals to the
        // user and dropped the stack, so failures were unactionable on
        // screen and undebuggable in the logs.
        debugPrint('[Search] Could not search screenshots: $error\n$stack');
        return AppErrorWidget(
          title: 'Search failed',
          message: "We couldn't search your screenshots. Please try again.",
          icon: Icons.search_off_rounded,
          onRetry: () => ref.invalidate(searchResultsProvider),
        );
      },
      data: (results) {
        final scope = _scopedCategory;
        final scoped = scope == null
            ? results
            : results
                  .where(
                    (result) => effectiveCategoryOf(result.category) == scope,
                  )
                  .toList(growable: false);
        if (results.isEmpty || scoped.isEmpty) {
          final hasScope = results.isNotEmpty && scope != null;
          return EmptyStateWidget(
            icon: Icons.search_off_rounded,
            title: hasScope ? 'No Results in $scope' : 'No Results Found',
            subtitle: hasScope
                ? 'Nothing in $scope matched "$query". Try fewer words, or '
                      'clear the category scope to search everywhere.'
                : 'Nothing matched "$query". Try fewer words, a merchant '
                      'name, or browse categories instead.',
            actionLabel: 'Browse Categories',
            onAction: () => context.go(AppRoutes.categories),
            secondaryActionLabel: 'Clear search',
            onSecondaryAction: () {
              _searchController.clear();
              ref.read(searchQueryProvider.notifier).state = '';
            },
          );
        }
        final categoryCounts = <String, int>{};
        for (final result in scoped) {
          final category = effectiveCategoryOf(result.category);
          categoryCounts[category] = (categoryCounts[category] ?? 0) + 1;
        }
        final categories = categoryCounts.keys.toList()..sort();
        // Ignore a stale selection that no longer exists after a live refresh.
        final selected = categories.contains(_resultCategory)
            ? _resultCategory
            : null;
        final categoryFiltered = selected == null
            ? scoped
            : scoped
                  .where(
                    (result) =>
                        effectiveCategoryOf(result.category) == selected,
                  )
                  .toList(growable: false);
        final visible = categoryFiltered
            .where(
              (result) =>
                  _resultStatus.matches(isProcessed: result.isProcessed),
            )
            .toList(growable: false);
        final sorted = sortByScreenshotOrder<ScreenshotModel>(
          visible,
          _resultSort,
          createdAt: (result) => result.createdAt,
          id: (result) => result.id,
          fileSize: (result) => result.fileSize ?? 0,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (categories.length > 1)
              _buildCategoryFilters(
                categories,
                selected,
                categoryCounts,
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SBSpacing.lg,
                0,
                SBSpacing.sm,
                SBSpacing.xs,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      selected == null
                          ? '${scoped.length} '
                                '${scoped.length == 1 ? 'result' : 'results'} '
                                'for "$query"'
                                '${scope == null ? '' : ' in $scope'}'
                          : '${visible.length} of ${scoped.length} '
                                '${scoped.length == 1 ? 'result' : 'results'} '
                                'in $selected',
                      key: const Key('searchResultCount'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: sb.textTertiary,
                      ),
                    ),
                  ),
                  if (_resultCategory != null ||
                      _resultStatus != ScreenshotStatusFilter.all ||
                      _scopedCategory != null)
                    IconButton(
                      key: const Key('clearSearchFilters'),
                      tooltip: 'Clear filters',
                      icon: const Icon(Icons.filter_alt_off_rounded),
                      onPressed: () => setState(() {
                        _resultCategory = null;
                        _resultStatus = ScreenshotStatusFilter.all;
                        _scopedCategory = null;
                      }),
                    ),
                  PopupMenuButton<ScreenshotStatusFilter>(
                    key: const Key('searchStatusFilter'),
                    tooltip: 'Status: ${_resultStatus.label}',
                    icon: Icon(
                      Icons.filter_list_rounded,
                      size: SBSizes.iconMd,
                      color: _resultStatus == ScreenshotStatusFilter.all
                          ? null
                          : theme.colorScheme.primary,
                    ),
                    onSelected: (filter) {
                      if (filter != _resultStatus) {
                        setState(() => _resultStatus = filter);
                      }
                    },
                    itemBuilder: (context) {
                      int countFor(ScreenshotStatusFilter filter) =>
                          categoryFiltered
                              .where(
                                (result) => filter.matches(
                                  isProcessed: result.isProcessed,
                                ),
                              )
                              .length;
                      return [
                        for (final filter in ScreenshotStatusFilter.values)
                          CheckedPopupMenuItem<ScreenshotStatusFilter>(
                            value: filter,
                            checked: filter == _resultStatus,
                            child: Row(
                              children: [
                                Expanded(child: Text(filter.label)),
                                Text(
                                  '${countFor(filter)}',
                                  key: Key('searchStatusCount_${filter.name}'),
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                      ];
                    },
                  ),
                  TextButton(
                    key: const Key('searchResultsClear'),
                    onPressed: () {
                      _searchController.clear();
                      ref.read(searchQueryProvider.notifier).state = '';
                      if (_resultCategory != null ||
                          _resultStatus != ScreenshotStatusFilter.all ||
                          _scopedCategory != null) {
                        setState(() {
                          _resultCategory = null;
                          _resultStatus = ScreenshotStatusFilter.all;
                          _scopedCategory = null;
                        });
                      }
                    },
                    child: const Text('Clear'),
                  ),
                  PopupMenuButton<ScreenshotSortOrder>(
                    key: const Key('searchSortMenu'),
                    tooltip: 'Sort: ${_resultSort.label}',
                    iconSize: SBSizes.iconMd,
                    icon: const Icon(Icons.sort_rounded),
                    onSelected: (order) {
                      if (order != _resultSort) {
                        setState(() => _resultSort = order);
                      }
                    },
                    itemBuilder: (context) => [
                      for (final order in ScreenshotSortOrder.values)
                        CheckedPopupMenuItem<ScreenshotSortOrder>(
                          value: order,
                          checked: order == _resultSort,
                          child: Text(order.label),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(child: _buildResultList(theme, sb, sorted, query)),
          ],
        );
      },
    );
  }

  Widget _buildCategoryFilters(
    List<String> categories,
    String? selected,
    Map<String, int> counts,
  ) {
    final total = counts.values.fold<int>(0, (sum, count) => sum + count);
    return SizedBox(
      height: 44,
      child: ListView(
        key: const Key('searchCategoryFilters'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: SBSpacing.lg),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: SBSpacing.sm),
            child: ChoiceChip(
              key: const Key('searchCategoryChip_All'),
              tooltip: 'Show every category',
              label: Text('All ($total)'),
              selected: selected == null,
              onSelected: (_) => setState(() => _resultCategory = null),
            ),
          ),
          for (final category in categories)
            Padding(
              padding: const EdgeInsets.only(right: SBSpacing.sm),
              child: ChoiceChip(
                key: Key('searchCategoryChip_$category'),
                label: Text('$category (${counts[category] ?? 0})'),
                selected: selected == category,
                onSelected: (_) => setState(() => _resultCategory = category),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildResultList(
    ThemeData theme,
    ScreenshotBrainThemeExtension sb,
    List<ScreenshotModel> results,
    String query,
  ) {
    return ListView.builder(
      key: const Key('searchResultsList'),
      padding: const EdgeInsets.symmetric(horizontal: SBSpacing.lg),
      itemCount: results.length,
      itemBuilder: (context, index) {
        final screenshot = results[index];
        final trimmedText = (screenshot.extractedText ?? '').trim();
        final textPreview = trimmedText.isEmpty
            ? 'No text extracted'
            : trimmedText;
        final dateStr = screenshot.createdAt.formatted;
        final bucket = effectiveCategoryOf(screenshot.category);
        final catColor = screenshotCategoryStyle(bucket).color;

        return Padding(
          padding: const EdgeInsets.only(bottom: SBSpacing.md),
          child: SbCard(
            key: ValueKey('searchResult_${screenshot.id}'),
            padding: EdgeInsets.zero,
            semanticLabel: '$bucket screenshot, $dateStr',
            onTap: () => context.push(
              AppRoutes.screenshotDetail(screenshot.id.toString()),
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(SBRadius.xl),
                      bottomLeft: Radius.circular(SBRadius.xl),
                    ),
                    child: SizedBox(
                      width: 88,
                      // Decode at 2x the rendered width, with the shared
                      // skeleton/fade so a result row never flashes blank
                      // while its thumbnail loads.
                      child: SbFileImage(
                        path: screenshot.filePath,
                        decodeWidth: 176,
                        errorBuilder: (_, _, _) => Container(
                          color: theme.colorScheme.surfaceContainerHighest,
                          child: const Icon(Icons.broken_image_rounded),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: SBSpacing.md),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: SBSpacing.md,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: catColor,
                                  borderRadius: BorderRadius.circular(
                                    SBRadius.full,
                                  ),
                                ),
                              ),
                              const SizedBox(width: SBSpacing.xs),
                              // Category labels are OCR output, not the
                              // canonical vocabulary: an unbounded Text
                              // here pushed the fixed-width row past the
                              // card edge on narrow screens.
                              Expanded(
                                child: Text(
                                  bucket,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: catColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: SBSpacing.sm),
                          _HighlightedText(
                            text: textPreview,
                            query: query,
                            style: theme.textTheme.bodySmall?.copyWith(
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: SBSpacing.xs),
                          Text(
                            dateStr,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: sb.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: SBSpacing.sm),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: sb.textTertiary,
                      size: SBSizes.iconMd,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HighlightedText extends StatelessWidget {
  final String text;
  final String query;
  final TextStyle? style;

  const _HighlightedText({required this.text, required this.query, this.style});

  static final _whitespace = RegExp(r'\s+');

  static String _escapeForRegExp(String input) => input.splitMapJoin(
    RegExp(r'[.*+?^${}()|[\]\\]'),
    onMatch: (m) => '\\${m[0]}',
    onNonMatch: (n) => n,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final baseStyle = style ?? theme.textTheme.bodySmall;

    // Matching is per-token (AND), so results can contain the words far
    // apart and never the contiguous phrase the user typed; highlight every
    // token occurrence instead of only exact-phrase hits.
    final tokens = query
        .split(_whitespace)
        .where((token) => token.isNotEmpty)
        .toList();
    if (tokens.isEmpty) {
      return _plainText(baseStyle);
    }

    final pattern = RegExp(
      tokens.map(_escapeForRegExp).join('|'),
      caseSensitive: false,
    );
    final matches = pattern.allMatches(text).toList();
    if (matches.isEmpty) {
      return _plainText(baseStyle);
    }

    final highlightStyle = (baseStyle ?? const TextStyle()).copyWith(
      backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.2),
      color: theme.colorScheme.primary,
    );
    final children = <InlineSpan>[];
    var cursor = 0;
    for (final match in matches) {
      if (match.start > cursor) {
        children.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      children.add(TextSpan(text: match[0], style: highlightStyle));
      cursor = match.end;
    }
    if (cursor < text.length) {
      children.add(TextSpan(text: text.substring(cursor)));
    }

    return RichText(
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      // RichText does not inherit the ambient scaler/direction the way Text
      // does; without these the highlighted preview ignored the user's font
      // scale and rendered LTR inside an RTL screen.
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
      text: TextSpan(style: baseStyle, children: children),
    );
  }

  Widget _plainText(TextStyle? textStyle) {
    return Text(
      text,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: textStyle,
    );
  }
}
