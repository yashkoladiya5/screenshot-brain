import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/providers/settings_provider.dart';
import 'package:isar/isar.dart';
import '../../../services/database_service.dart';
import '../../../shared/models/screenshot_model.dart';

/// How long search results wait for a "quiet" period before hitting the
/// database. Typing restarts this timer, so intermediate keystrokes never
/// reach the backend.
const Duration searchDebounceDuration = Duration(milliseconds: 300);

/// Normalizes a raw user query: trims, collapses consecutive whitespace into
/// single spaces and lowercases for case-insensitive matching.
String normalizeSearchQuery(String raw) =>
    raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// Case-insensitive matching against extracted text, file path and category.
/// The [normalizedQuery] must already be trimmed / whitespace-collapsed /
/// lowercased. Matching uses AND semantics per whitespace-separated token:
/// every token must appear somewhere in the screenshot (text, path or
/// category), but not necessarily as one contiguous phrase — "train ticket"
/// matches a booking screenshot whose file name says `train` and whose OCR
/// text says `ticket`. An empty [normalizedQuery] never matches (callers
/// keep their last results instead of re-querying).
bool screenshotMatchesQuery(
  ScreenshotModel screenshot,
  String normalizedQuery,
) {
  if (normalizedQuery.isEmpty) return false;
  final text = screenshot.extractedText?.toLowerCase() ?? '';
  final path = screenshot.filePath.toLowerCase();
  final category = screenshot.category?.toLowerCase() ?? '';
  return normalizedQuery
      .split(' ')
      .every(
        (token) =>
            text.contains(token) ||
            path.contains(token) ||
            category.contains(token),
      );
}

/// The tokens of a normalized query, used to highlight each word in a
/// result row. Blank tokens are dropped so `'a  b'` highlights `a` and `b`,
/// and repeats are collapsed: scoring `'otp otp'` twice inflated the match
/// score and let a duplicate word outrank a genuinely more relevant row.
List<String> searchTokens(String normalizedQuery) {
  final seen = <String>{};
  return [
    for (final token in normalizedQuery.split(' '))
      if (token.trim().isNotEmpty && seen.add(token)) token,
  ];
}

/// How many of [tokens] appear in [screenshot], for ranking results that
/// match several words above ones that match a single generic word.
int matchScore(ScreenshotModel screenshot, List<String> tokens) {
  if (tokens.isEmpty) return 0;
  final haystack = [
    screenshot.extractedText?.toLowerCase() ?? '',
    screenshot.filePath.toLowerCase(),
    screenshot.category?.toLowerCase() ?? '',
  ].join(' ');
  var score = 0;
  for (final token in tokens) {
    if (haystack.contains(token)) score++;
  }
  return score;
}

/// Results ordered by relevance: more matched words first, then newest
/// captures, so a two-word hit for "train ticket" leads the list instead of
/// whichever row the database returned first.
List<ScreenshotModel> rankScreenshots(
  Iterable<ScreenshotModel> results,
  String normalizedQuery,
) {
  final tokens = searchTokens(normalizedQuery);
  // Score once per row instead of once per comparator call. `matchScore`
  // rebuilds a haystack from the full OCR text, so scoring inside `sort`
  // repeated that work O(n log n) times and made long searches janky.
  final scored = [
    for (final model in results)
      (model: model, score: matchScore(model, tokens)),
  ];
  scored.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;
    final byNewest = b.model.createdAt.compareTo(a.model.createdAt);
    // Bulk imports share a timestamp; without an id tie-break the order of
    // equally relevant results depended on the table scan.
    return byNewest != 0 ? byNewest : b.model.id.compareTo(a.model.id);
  });
  return [for (final entry in scored) entry.model];
}

/// A one-line result summary: `12 results for "train"`, or the empty-state
/// copy when nothing matched.
String searchSummary(int count, String normalizedQuery) {
  if (normalizedQuery.isEmpty) return 'Search your screenshots';
  if (count == 0) return 'No matches for "$normalizedQuery"';
  return count == 1
      ? '1 result for "$normalizedQuery"'
      : '$count results for "$normalizedQuery"';
}

/// Pure in-memory filtering used by both the default DB-backed searcher and
/// tests.
List<ScreenshotModel> filterScreenshotsByQuery(
  Iterable<ScreenshotModel> all,
  String normalizedQuery,
) {
  if (normalizedQuery.isEmpty) return const [];
  return all.where((s) => screenshotMatchesQuery(s, normalizedQuery)).toList();
}

/// Data-source seam for [searchResultsProvider]. Overridable in tests so the
/// debounce/retry logic can be exercised without a running Isar database.
typedef ScreenshotSearcher =
    Future<List<ScreenshotModel>> Function(String normalizedQuery);

final screenshotSearcherProvider = Provider<ScreenshotSearcher>((ref) {
  return (normalizedQuery) async {
    final db = DatabaseService.db;
    final all = await db.screenshotModels.where().findAll();
    return filterScreenshotsByQuery(all, normalizedQuery);
  };
});

final searchQueryProvider = StateProvider<String>((ref) => '');

/// Most recent distinct queries kept for the search screen's "Recent" row.
const int kMaxRecentSearches = AppSettings.maxRecentSearches;

/// Recent search history, persisted with the rest of the app settings.
///
/// A submitted query is a small but real user preference: retyping the same
/// merchant after a restart was the main complaint with the old session-only
/// list. Writes go through [SettingsNotifier] so they share its debounced,
/// atomic file persistence instead of opening a second store.
class RecentSearchesNotifier extends Notifier<List<String>> {
  @override
  List<String> build() => ref.watch(settingsProvider).recentSearches;

  /// Records [raw] as the newest query, collapsing whitespace and moving an
  /// existing copy to the front instead of duplicating it.
  void record(String raw) {
    final display = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (display.isEmpty) return;
    final key = display.toLowerCase();
    final next = <String>[
      display,
      for (final query in state)
        if (query.toLowerCase() != key) query,
    ];
    final capped = List<String>.unmodifiable(next.take(kMaxRecentSearches));
    // Update local state first so the chip row repaints on this frame; the
    // settings write below persists the same list and rebuilds the notifier.
    state = capped;
    ref.read(settingsProvider.notifier).setRecentSearches(capped);
  }

  /// Forgets a single recorded query, matching case-insensitively.
  void remove(String query) {
    final key = query.toLowerCase();
    final next = state
        .where((entry) => entry.toLowerCase() != key)
        .toList(growable: false);
    state = List.unmodifiable(next);
    ref.read(settingsProvider.notifier).setRecentSearches(next);
  }

  /// Forgets every recorded query.
  void clear() {
    state = const [];
    ref.read(settingsProvider.notifier).setRecentSearches(const []);
  }
}

final recentSearchesProvider =
    NotifierProvider<RecentSearchesNotifier, List<String>>(
      RecentSearchesNotifier.new,
    );

/// Debounced, error-aware search results.
///
/// - Every keystroke restarts a single [Timer]; the backend is only queried
///   once the user stops typing for [searchDebounceDuration].
/// - Queries are normalized (trim / collapse whitespace / lowercase) and
///   matched with per-word AND semantics (see [screenshotMatchesQuery]).
/// - Empty or whitespace-only queries keep the last non-empty results.
/// - Late responses or failures from abandoned queries are discarded.
/// - Backend failures surface as `AsyncError` instead of being swallowed.
class SearchResultsNotifier extends AsyncNotifier<List<ScreenshotModel>> {
  Timer? _debounceTimer;
  Completer<void>? _wake;
  int _buildId = 0;
  List<ScreenshotModel> _lastResults = const [];

  @override
  Future<List<ScreenshotModel>> build() async {
    final buildId = ++_buildId;
    final normalized = normalizeSearchQuery(ref.watch(searchQueryProvider));

    // Cancel/restart the debounce window on every keystroke and wake any
    // stale build awaiting its completer so it can exit early.
    _debounceTimer?.cancel();
    final previousWake = _wake;
    if (previousWake != null && !previousWake.isCompleted) {
      previousWake.complete();
    }

    if (normalized.isEmpty) {
      return _lastResults;
    }

    final wake = Completer<void>();
    _wake = wake;
    ref.onDispose(() {
      _debounceTimer?.cancel();
      if (!wake.isCompleted) {
        wake.complete();
      }
    });
    _debounceTimer = Timer(searchDebounceDuration, wake.complete);
    await wake.future;

    // A newer keystroke already started a fresher build; ignore this one.
    if (buildId != _buildId) return _lastResults;
    _debounceTimer?.cancel();

    // Re-read the query after the wait in case it changed while awaiting.
    final currentQuery = normalizeSearchQuery(ref.read(searchQueryProvider));
    if (currentQuery.isEmpty) return _lastResults;

    // The fetch is raced against newer keystrokes: a response (or failure)
    // that lands after a fresher build started belongs to an abandoned
    // query and must never become the current state nor the "last results"
    // an empty query would resurrect.
    try {
      final results = await ref.read(screenshotSearcherProvider)(currentQuery);
      if (buildId != _buildId) return _lastResults;
      // Rank before publishing: the searcher returns database order, so a
      // row matching one generic word could lead a row matching both words.
      // `rankScreenshots` is the documented relevance contract; it was
      // implemented but never wired into the actual search flow.
      final ranked = rankScreenshots(results, currentQuery);
      _lastResults = ranked;
      return ranked;
    } catch (error) {
      if (buildId != _buildId) return _lastResults;
      // Surfaces as AsyncError on this provider; the screen shows a retry.
      rethrow;
    }
  }
}

final searchResultsProvider =
    AsyncNotifierProvider<SearchResultsNotifier, List<ScreenshotModel>>(
      SearchResultsNotifier.new,
    );

/// Default suggestion chips shown before the user has typed anything.
const List<String> defaultSearchSuggestions = [
  'Amazon order',
  'Train ticket',
  'Phone number',
  'Electricity bill',
  'UPI payment',
  'GPAY',
  'Address',
  'OTP',
  'Invoice',
  'Receipt',
];

final searchSuggestionsProvider = Provider<List<String>>(
  (ref) => defaultSearchSuggestions,
);

/// Suggestions narrowed to the current query: case-insensitive prefix match
/// first, then substring matches, capped at [limit]. An empty query returns
/// the first [limit] defaults so the chip row is never blank.
List<String> filterSuggestions(
  String rawQuery,
  List<String> suggestions, {
  int limit = 6,
}) {
  // `take` throws on a negative count; a caller sizing the chip row from a
  // narrow layout can compute a negative budget, so clamp instead of crash.
  final safeLimit = limit < 0 ? 0 : limit;
  final query = normalizeSearchQuery(rawQuery);
  if (query.isEmpty) return suggestions.take(safeLimit).toList();
  final prefix = <String>[];
  final contains = <String>[];
  for (final suggestion in suggestions) {
    final lower = suggestion.toLowerCase();
    if (lower.startsWith(query)) {
      prefix.add(suggestion);
    } else if (lower.contains(query)) {
      contains.add(suggestion);
    }
  }
  return [...prefix, ...contains].take(safeLimit).toList();
}

/// True when [query] is long enough to run a search (one non-space char).
bool isSearchableQuery(String query) => normalizeSearchQuery(query).isNotEmpty;

/// Helpers over the current search result list for the results header.
extension SearchResultStats on List<ScreenshotModel> {
  /// Distinct categories represented in these results.
  int get categorySpread {
    final seen = <String>{};
    for (final result in this) {
      final category = (result.category ?? '').trim();
      if (category.isNotEmpty) seen.add(category);
    }
    return seen.length;
  }

  /// True when every result matched by text rather than only by file name.
  bool get allHaveText =>
      isNotEmpty &&
      every((result) => (result.extractedText ?? '').trim().isNotEmpty);

  /// A short count label (`1 result`, `12 results`).
  String get countLabel => length == 1 ? '1 result' : '$length results';
}
