import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import '../../../services/database_service.dart';
import '../../../shared/models/screenshot_model.dart';

/// Canonical category vocabulary shared across the app. Must stay aligned
/// with `CategorizationService` output labels.
const List<String> kCategoryList = [
  'Payments',
  'UPI Receipts',
  'Shopping',
  'Travel Tickets',
  'Bills',
  'Documents',
  'OTP Screenshots',
  'Addresses',
  'Notes',
  'Social Media',
  'Other',
];

/// Bucket that receives screenshots which have not been categorized yet.
const String kUncategorizedBucket = 'Other';

/// Category a stored row belongs to: uncategorized rows (`category == null`)
/// and blank/padded labels live in the `Other` bucket. Trimming (and folding
/// empties) is what every other surface already promises —
/// `ScreenshotItem.categoryDisplay`, `ExpenseSnapshot.byCategory` and
/// `AnalyticsService` all normalize on the trimmed value; without it a row
/// saved with `category: ''` was counted under a nameless bucket and the
/// Categories screen rendered a card whose title was literally blank.
String effectiveCategoryOf(String? storedCategory) {
  final trimmed = (storedCategory ?? '').trim();
  return trimmed.isEmpty ? kUncategorizedBucket : trimmed;
}

/// Counts rows by [effectiveCategoryOf], the same bucketing the category
/// badges promise. Kept pure so the count/query symmetry can be tested
/// without a database.
Map<String, int> countByBucket(Iterable<String?> storedCategories) {
  final counts = <String, int>{};
  for (final stored in storedCategories) {
    final bucket = effectiveCategoryOf(stored);
    counts[bucket] = (counts[bucket] ?? 0) + 1;
  }
  return counts;
}

/// Whether the listing for [bucket] must also return uncategorized rows.
/// The `Other` badge counts those rows, so its query has to include them;
/// every other bucket matches only its exact label.
bool bucketQueryIncludesNulls(String bucket) => bucket == kUncategorizedBucket;

/// Whether a stored row counted into [bucket] is returned by that bucket's
/// listing — the symmetry contract between [categoryCountsProvider] and
/// [screenshotsByCategoryProvider].
bool screenshotMatchesBucket(String? storedCategory, String bucket) =>
    effectiveCategoryOf(storedCategory) == bucket;

/// Rows belonging to [bucket], using the same normalisation as
/// [countByBucket].
///
/// The old query compared raw stored strings against the bucket and only
/// OR'd `categoryIsNull` for `Other`. That made padded labels (`' Bills '`)
/// invisible in every listing even though they were counted in that bucket,
/// and blank labels (`''`, `'  '`) missing from `Other` entirely. Filtering
/// through [screenshotMatchesBucket] keeps the badge and the screen in sync.
List<ScreenshotModel> screenshotsInBucket(
  Iterable<ScreenshotModel> all,
  String bucket,
) {
  return [
    for (final screenshot in all)
      if (screenshotMatchesBucket(screenshot.category, bucket)) screenshot,
  ];
}

/// Orders raw category counts for display: most screenshots first, then by
/// the canonical vocabulary order, then alphabetically for unknown extras.
///
/// When [includeEmpty] is true, every canonical category appears even with a
/// zero count; counts for categories outside [canonical] are kept regardless.
Map<String, int> orderCategoryCounts(
  Map<String, int> raw, {
  List<String> canonical = kCategoryList,
  bool includeEmpty = false,
}) {
  final entries = <String, int>{};
  if (includeEmpty) {
    for (final category in canonical) {
      entries[category] = raw[category] ?? 0;
    }
  }
  for (final entry in raw.entries) {
    if (entry.value > 0 || !includeEmpty) {
      entries[entry.key] = entry.value;
    }
  }

  // Precompute ranks instead of `canonical.indexOf` inside the comparator:
  // the sort calls the rank lookup O(n log n) times, and the list grows with
  // every OCR-invented category on large libraries.
  final ranks = <String, int>{
    for (var i = 0; i < canonical.length; i++) canonical[i]: i,
  };
  int canonicalRank(String category) => ranks[category] ?? canonical.length;

  final ordered = entries.entries.toList()
    ..sort((a, b) {
      final byCount = b.value.compareTo(a.value);
      if (byCount != 0) return byCount;
      final byCanonical = canonicalRank(a.key).compareTo(canonicalRank(b.key));
      if (byCanonical != 0) return byCanonical;
      return a.key.compareTo(b.key);
    });
  return Map<String, int>.fromEntries(ordered);
}

final categoryListProvider = Provider<List<String>>((ref) {
  return kCategoryList;
});

/// Total screenshots across every bucket.
int totalCategoryCount(Map<String, int> counts) =>
    counts.values.fold(0, (sum, value) => sum + value);

/// Share of all screenshots in [category] as a 0..1 fraction; 0 when the
/// library is empty so progress bars never divide by zero.
double categoryShare(Map<String, int> counts, String category) {
  final total = totalCategoryCount(counts);
  if (total <= 0) return 0;
  return ((counts[category] ?? 0) / total).clamp(0.0, 1.0);
}

/// Buckets that actually contain screenshots, in display order.
List<String> nonEmptyCategories(Map<String, int> counts) => [
  for (final entry in counts.entries)
    if (entry.value > 0) entry.key,
];

/// True when [category] is part of the canonical vocabulary (so the UI can
/// distinguish a known category from an OCR-invented one).
bool isCanonicalCategory(String category) => kCategoryList.contains(category);

/// A label that always fits a card title: canonical categories as-is, any
/// unknown bucket grouped under `Other` so an OCR-invented label does not
/// create a one-off tile.
String displayCategoryOf(String? storedCategory) {
  final bucket = effectiveCategoryOf(storedCategory);
  return isCanonicalCategory(bucket) ? bucket : kUncategorizedBucket;
}

/// The number of screenshots in [category], defaulting to 0 for a bucket
/// that is not in [counts] yet.
int countOf(Map<String, int> counts, String category) => counts[category] ?? 0;

/// The largest bucket's count, or 0 for an empty library. Bars scale against
/// this so the biggest category always renders full-width.
int largestBucketCount(Map<String, int> counts) {
  var largest = 0;
  for (final value in counts.values) {
    if (value > largest) largest = value;
  }
  return largest;
}

/// 0..1 bar length for [category] relative to the largest bucket; 0 when the
/// library is empty so charts never divide by zero.
double categoryBarRatio(Map<String, int> counts, String category) {
  final largest = largestBucketCount(counts);
  if (largest <= 0) return 0;
  return (countOf(counts, category) / largest).clamp(0.0, 1.0);
}

/// A `label`/`count` pair list for the category grid, most-filled first and
/// with zero-count buckets dropped. Unknown buckets are folded under `Other`
/// and their counts summed, matching [displayCategoryOf].
List<({String label, int count})> displayCategoryRows(Map<String, int> counts) {
  final folded = <String, int>{};
  for (final entry in counts.entries) {
    final label = displayCategoryOf(entry.key);
    folded[label] = (folded[label] ?? 0) + entry.value;
  }
  final ordered = orderCategoryCounts(folded);
  return [
    for (final entry in ordered.entries)
      if (entry.value > 0) (label: entry.key, count: entry.value),
  ];
}

/// The bucket with the most screenshots, or null when the library is empty.
///
/// Ties resolve to the earlier entry in [counts], which is already in
/// canonical display order, so the "top category" chip never flickers between
/// equally sized buckets.
String? topCategory(Map<String, int> counts) {
  String? best;
  var bestCount = 0;
  for (final entry in counts.entries) {
    if (entry.value > bestCount) {
      best = entry.key;
      bestCount = entry.value;
    }
  }
  return best;
}

/// Number of buckets that contain at least one screenshot.
int occupiedCategoryCount(Map<String, int> counts) =>
    counts.values.where((value) => value > 0).length;

/// Percentage of the library in [category], rounded for display (`0..100`).
int categoryPercent(Map<String, int> counts, String category) =>
    (categoryShare(counts, category) * 100).round();

/// The [limit] fullest buckets, highest count first.
///
/// Used by the categories screen summary so it can show a short "top
/// categories" strip without re-sorting the whole map in the widget.
List<MapEntry<String, int>> topCategoriesByCount(
  Map<String, int> counts, {
  int limit = 3,
}) {
  if (limit <= 0) return const <MapEntry<String, int>>[];
  final entries = counts.entries.where((entry) => entry.value > 0).toList()
    ..sort((a, b) {
      final byCount = b.value.compareTo(a.value);
      // Stable alphabetical tie-break: equal counts must not reorder
      // between rebuilds depending on map insertion order.
      return byCount != 0 ? byCount : a.key.compareTo(b.key);
    });
  return entries.take(limit).toList(growable: false);
}

/// True when every screenshot lives in a single bucket.
///
/// The categories screen uses this to skip the share bars, which carry no
/// information when one bucket holds 100% of the library.
bool hasSingleCategory(Map<String, int> counts) =>
    occupiedCategoryCount(counts) == 1;

/// When true, the categories screen lists buckets alphabetically instead of
/// by usage count. Session-scoped: it is a view preference, not app config.
final categorySortByNameProvider = StateProvider<bool>((ref) => false);

final categoryCountsProvider = FutureProvider<Map<String, int>>((ref) async {
  final db = DatabaseService.db;
  final all = await db.screenshotModels.where().findAll();
  final counts = countByBucket(all.map((screenshot) => screenshot.category));
  return orderCategoryCounts(counts);
});

final screenshotsByCategoryProvider =
    FutureProvider.family<List<ScreenshotModel>, String>((ref, category) async {
      final db = DatabaseService.db;
      // Read in the canonical display order, then bucket in memory with the
      // exact predicate the badge counts use. Isar cannot express "trimmed
      // and blank-folded", so a raw filter would keep the two surfaces
      // disagreeing for padded/blank labels.
      final all = await db.screenshotModels
          .where()
          .sortByCreatedAtDesc()
          .thenByIdDesc()
          .findAll();
      return screenshotsInBucket(all, category);
    });

/// Counting helpers over a category count map for the summary header.
extension CategoryCountSummary on Map<String, int> {
  /// How many buckets hold at least one screenshot.
  int get filledBucketCount => values.where((count) => count > 0).length;

  /// The bucket with the highest count, or null when empty.
  String? get dominantBucket {
    String? best;
    var bestCount = 0;
    for (final entry in entries) {
      if (entry.value > bestCount) {
        best = entry.key;
        bestCount = entry.value;
      }
    }
    return best;
  }

  /// True when every canonical category has been seen at least once.
  bool get coversVocabulary =>
      kCategoryList.every((category) => (this[category] ?? 0) > 0);
}
