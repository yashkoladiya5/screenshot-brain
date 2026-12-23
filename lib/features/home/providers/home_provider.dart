import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import '../../../core/utils/num_extensions.dart';
import '../../../services/database_service.dart';
import '../../../shared/models/screenshot_model.dart';
import '../../expenses/models/expense_item.dart';
import '../../expenses/providers/expense_provider.dart';

class HomeStats {
  final int screenshotCount;
  final int expenseCount;
  final int unprocessedCount;
  final double totalExpenses;

  /// Sum of expenses dated in the current calendar month.
  final double monthlyExpenses;

  /// Spend per category across all known expenses.
  final Map<String, double> expensesByCategory;

  /// Number of expenses per category, keyed like [expensesByCategory].
  final Map<String, int> expenseCountsByCategory;

  final List<ExpenseItem> recentExpenses;

  const HomeStats({
    required this.screenshotCount,
    required this.expenseCount,
    required this.unprocessedCount,
    required this.totalExpenses,
    required this.recentExpenses,
    this.monthlyExpenses = 0,
    this.expensesByCategory = const {},
    this.expenseCountsByCategory = const {},
  });

  /// True when there is nothing worth showing on the dashboard yet, used to
  /// route to the first-run empty state instead of an all-zero grid.
  bool get isEmpty => screenshotCount == 0 && expenseCount == 0;

  /// Human count of what the library holds: `12 screenshots · 3 expenses`.
  String get libraryLine {
    final shots = screenshotCount == 1
        ? '1 screenshot'
        : '$screenshotCount screenshots';
    final expenses = expenseCount == 1 ? '1 expense' : '$expenseCount expenses';
    return '$shots · $expenses';
  }

  /// True when screenshots exist but none has been processed yet, so the
  /// dashboard can prompt the user to run the first scan.
  bool get needsFirstScan => screenshotCount > 0 && unprocessedCount > 0;

  /// Fraction (0..1) of screenshots already processed; 0 when there are
  /// none, so progress bars never divide by zero.
  double get processedRatio {
    if (screenshotCount <= 0) return 0;
    final processed = screenshotCount - unprocessedCount;
    return (processed / screenshotCount).clamp(0.0, 1.0);
  }

  /// Average spend per recorded expense; 0 when there are none.
  ///
  /// A non-finite total (a corrupted OCR amount that slipped through a
  /// legacy row) would otherwise render `NaN` in the dashboard summary.
  double get averageExpense {
    if (expenseCount <= 0 || !totalExpenses.isFinite) return 0;
    return totalExpenses / expenseCount;
  }

  /// Share of this month's spend against the all-time total (0..1).
  double get monthlyShare {
    if (totalExpenses <= 0 || !totalExpenses.isFinite) return 0;
    if (!monthlyExpenses.isFinite) return 0;
    return (monthlyExpenses / totalExpenses).clamp(0.0, 1.0);
  }

  /// Categories ordered by spend, highest first.
  ///
  /// Only positive, finite totals are included: refund-only and zero buckets
  /// used to head the breakdown (and feed percentage shares) even though the
  /// dashboard's own expense snapshot filters them out.
  List<MapEntry<String, double>> get topCategories {
    final entries =
        [
          for (final entry in expensesByCategory.entries)
            if (entry.value > 0 && entry.value.isFinite) entry,
        ]..sort((a, b) {
          final byTotal = b.value.compareTo(a.value);
          // Name tie-break keeps the order stable for equal totals instead of
          // inheriting whatever insertion order the map happened to have.
          return byTotal != 0 ? byTotal : a.key.compareTo(b.key);
        });
    return entries;
  }

  /// The single largest category spend, or null when there is no data.
  MapEntry<String, double>? get topCategory =>
      topCategories.isEmpty ? null : topCategories.first;

  /// Number of screenshots already processed (never negative).
  int get processedCount {
    final processed = screenshotCount - unprocessedCount;
    return processed < 0 ? 0 : processed;
  }

  /// True when every stored screenshot has been processed.
  bool get isFullyProcessed => screenshotCount > 0 && unprocessedCount == 0;

  /// True when there is spend recorded for the current month.
  bool get hasMonthlySpend => monthlyExpenses > 0;

  /// True when at least one expense row is available for the recent list.
  bool get hasRecentExpenses => recentExpenses.isNotEmpty;

  /// True when the category breakdown has anything to render.
  bool get hasCategoryBreakdown => expensesByCategory.isNotEmpty;

  /// Spend per category as a percentage of the all-time total, in the same
  /// order as [topCategories]. Empty when nothing has been spent.
  Map<String, double> get categoryShares {
    if (totalExpenses <= 0 || !totalExpenses.isFinite) return const {};
    return {
      for (final entry in topCategories)
        entry.key: (entry.value / totalExpenses) * 100,
    };
  }

  /// The most recent expense, or null when none is recorded.
  ExpenseItem? get latestExpense =>
      recentExpenses.isEmpty ? null : recentExpenses.first;

  /// Number of screenshots still waiting for OCR.
  int get pendingCount => unprocessedCount < 0 ? 0 : unprocessedCount;

  /// True when a scan is worth offering: there is work left to do.
  bool get hasPendingWork => pendingCount > 0;

  /// Percentage of screenshots processed, rounded for display (`0..100`).
  int get processedPercent => (processedRatio * 100).round();

  /// Spend per category as a fraction of the all-time total (`0..1`).
  ///
  /// Unlike [categoryShares] (percentages for labels) this is the raw ratio
  /// a progress bar or pie slice expects.
  Map<String, double> get categoryRatios {
    if (totalExpenses <= 0 || !totalExpenses.isFinite) return const {};
    return {
      for (final entry in topCategories)
        entry.key: (entry.value / totalExpenses).clamp(0.0, 1.0),
    };
  }

  /// The [limit] highest-spend categories, for a compact breakdown card.
  List<MapEntry<String, double>> topCategoriesLimited([int limit = 3]) {
    if (limit <= 0) return const <MapEntry<String, double>>[];
    return topCategories.take(limit).toList(growable: false);
  }

  /// How many categories are hidden by [topCategoriesLimited].
  int hiddenCategoryCount([int limit = 3]) {
    final hidden = topCategories.length - limit;
    return hidden < 0 ? 0 : hidden;
  }

  /// The processed count as a 0..100 integer, for compact ring labels.
  /// Alias of [processedPercent] kept for callers that read the longer name.
  int get processedPercentage => processedPercent;

  /// True when every screenshot has been processed and there is at least
  /// one, i.e. the dashboard can show a success state instead of a progress
  /// bar. Alias of [isFullyProcessed].
  bool get isLibraryUpToDate => isFullyProcessed;

  /// Average spend per category in [expensesByCategory]; 0 when empty.
  ///
  /// Guards a non-finite total like [averageExpense] does: a corrupted legacy
  /// amount would otherwise render `NaN/₹` in the category summary.
  double get averageCategorySpend {
    final categories = topCategories;
    if (categories.isEmpty || !totalExpenses.isFinite) return 0;
    return totalExpenses / categories.length;
  }

  /// A compact one-liner for the mini header: `₹4,320.00 this month · 85%
  /// processed`, degrading gracefully when nothing is recorded.
  String get compactSummary {
    if (isEmpty) return 'Nothing indexed yet';
    final processed = processedPercentage;
    if (hasMonthlySpend) {
      // Same Indian-grouped rupee formatting as every other money label;
      // `toStringAsFixed(2)` rendered ₹129900.00 in the header next to
      // ₹1,29,900.00 cards.
      return '${monthlyExpenses.toIndianRupees()} this month · '
          '$processed% processed';
    }
    return '$processed% processed';
  }

  /// A short status line for the dashboard header.
  ///
  /// Keeps the copy logic out of the widget so it can be unit tested and
  /// reused by the home screen's semantics label.
  String get statusLine {
    if (isEmpty) return 'No screenshots indexed yet';
    if (hasPendingWork) {
      return '$pendingCount of $screenshotCount screenshots still processing';
    }
    return '$screenshotCount screenshots indexed';
  }
}

/// Number of stored screenshots without pulling every row into memory.
final screenshotCountProvider = FutureProvider<int>((ref) async {
  final db = DatabaseService.db;
  return db.screenshotModels.count();
});

/// Screenshots that have not been processed yet, counted server-side.
final unprocessedCountProvider = FutureProvider<int>((ref) async {
  final db = DatabaseService.db;
  return db.screenshotModels.filter().isProcessedEqualTo(false).count();
});

/// Builds the dashboard payload from the shared data sources:
/// - expenses come from the single `expenseListProvider` scan, aggregated
///   in memory through the shared [ExpenseSnapshot] contract (sum-then-round
///   totals, canonical breakdown/recent lists — no ad-hoc float math at this
///   layer);
/// - screenshot figures use cheap Isar counts instead of full-table loads.
///
/// Riverpod invalidation only flows downstream: the scan/delete flows and
/// pull-to-refresh invalidate *this* provider alone, so a rebuild would
/// happily re-emit the cached pre-scan values of [screenshotCountProvider],
/// [unprocessedCountProvider] and the expense rows behind
/// [expenseSnapshotProvider]. Every recompute therefore *refreshes* its
/// sources — a forced re-read that, unlike `watch`, adds no upstream
/// subscription, so refreshing a source can never re-dirty homeStatsProvider
/// and spiral into recompute loops. Expenses are pulled exactly once per
/// rebuild and aggregated through the shared [ExpenseSnapshot] contract in
/// memory. Screenshots and expenses only change through paths that
/// invalidate this provider (scan pass, screenshot delete, manual refresh),
/// so dropping the watches costs no live updates.
///
/// Any backend failure propagates as AsyncError (no debugPrint-and-swallow).
final homeStatsProvider = FutureProvider<HomeStats>((ref) async {
  final expenses = await ref.refresh(expenseListProvider.future);
  final snapshot = ExpenseSnapshot.from(expenses);
  final screenshotCount = await ref.refresh(screenshotCountProvider.future);
  final unprocessedCount = await ref.refresh(unprocessedCountProvider.future);

  return HomeStats(
    screenshotCount: screenshotCount,
    expenseCount: snapshot.expenses.length,
    unprocessedCount: unprocessedCount,
    totalExpenses: snapshot.total,
    monthlyExpenses: snapshot.monthlyTotal,
    expensesByCategory: snapshot.byCategory,
    expenseCountsByCategory: () {
      final counts = <String, int>{};
      for (final expense in snapshot.expenses) {
        final stored = (expense.category ?? '').trim();
        final bucket = stored.isEmpty ? 'Other' : stored;
        counts[bucket] = (counts[bucket] ?? 0) + 1;
      }
      return counts;
    }(),
    recentExpenses: snapshot.recent.take(5).toList(),
  );
});

/// Read-only presentation helpers over [HomeStats] for the compact dashboard
/// header, kept out of the widget so they stay testable.
extension HomeStatsSummary on HomeStats {
  /// True when the first-run prompt should be shown instead of stats.
  bool get needsOnboarding => screenshotCount == 0;

  /// The category label with the highest spend, or null when none recorded.
  String? get topCategoryLabel {
    final entry = topCategory;
    return entry?.key;
  }

  /// A one-word health label for the processing pipeline.
  String get pipelineHealth {
    if (screenshotCount == 0) return 'Empty';
    if (unprocessedCount <= 0) return 'Up to date';
    return 'Processing';
  }
}
