import 'package:isar/isar.dart';
import '../../../core/utils/num_extensions.dart';
import '../../../services/analytics_service.dart';
import '../../../services/database_service.dart';
import '../../../shared/models/expense_model.dart';
import '../models/expense_item.dart';

/// Inclusive upper bound of the calendar day containing [date], expressed as
/// the last microsecond of that day (`23:59:59.999999`) and not `23:59:59`.
///
/// Isar's `between` filter includes both bounds, so a `23:59:59` end bound
/// silently drops anything timestamped in the final second of the day (Isar
/// stores sub-second `DateTime` precision). Pairing it with
/// [AnalyticsService.dateOnly] on the lower side gives every query the same
/// day-granularity window the analytics layer re-filters with.
DateTime endOfDayInclusive(DateTime date) =>
    DateTime(date.year, date.month, date.day, 23, 59, 59, 999, 999);

/// Inclusive `[start, end]` window Isar should use for the calendar month of
/// [month] (its day and time components are ignored).
(DateTime, DateTime) monthQueryWindow(DateTime month) {
  final start = DateTime(month.year, month.month, 1);
  return (start, endOfDayInclusive(DateTime(month.year, month.month + 1, 0)));
}

/// Inclusive `[start, end]` window Isar should use for the period a caller
/// means as `[start, end]` at day granularity.
(DateTime, DateTime) periodQueryWindow(DateTime start, DateTime end) =>
    (AnalyticsService.dateOnly(start), endOfDayInclusive(end));

class ExpenseRepository {
  final Isar db = DatabaseService.db;

  /// Every row whose effective date (`expenseDate ?? createdAt` — the rule
  /// [AnalyticsService.expenseDateOf] and `ExpenseSnapshot.monthlyTotal`
  /// document) falls inside `[start, end]`. Isar's `expenseDateBetween`
  /// silently excludes rows with a null `expenseDate`, so undated expenses —
  /// the ordinary outcome when the extractor finds an amount but no date —
  /// have to be pulled in through a second `createdAt` query; the two result
  /// sets are disjoint by construction (date present vs date null).
  Future<List<ExpenseModel>> _modelsWithEffectiveDateBetween(
    DateTime start,
    DateTime end,
  ) async {
    final dated = await db.expenseModels
        .filter()
        .expenseDateBetween(start, end)
        .findAll();
    final undated = await db.expenseModels
        .filter()
        .expenseDateIsNull()
        .createdAtBetween(start, end)
        .findAll();
    return [...dated, ...undated];
  }

  Future<List<ExpenseItem>> getAllExpenses() async {
    final models = await db.expenseModels.where().findAll();
    return models.map(_toItem).toList();
  }

  Future<List<ExpenseItem>> getExpensesByMonth(DateTime month) async {
    final (startOfMonth, endOfMonth) = monthQueryWindow(month);
    final models = await _modelsWithEffectiveDateBetween(
      startOfMonth,
      endOfMonth,
    );
    return models.map(_toItem).toList();
  }

  Future<List<ExpenseItem>> searchExpenses(String query) async {
    // A padded query matched nothing but its own spaces, and a whitespace-only
    // one ("   ", from a cleared field that never fired onChanged) skipped the
    // early return and searched for a literal space - which drops every
    // merchant without one. Normalise before deciding.
    final normalized = query.trim().toLowerCase().replaceAll(
      RegExp(r'\s+'),
      ' ',
    );
    if (normalized.isEmpty) return getAllExpenses();
    final all = await getAllExpenses();
    return all
        .where((expense) => expense.searchHaystack.contains(normalized))
        .toList();
  }

  Future<double> getTotalExpenses() async {
    final all = await getAllExpenses();
    double total = 0;
    for (final e in all) {
      final amount = e.amount;
      // Non-finite OCR values are skipped rather than folded into the total.
      if (amount == null || !amount.isFinite) continue;
      total += amount;
    }
    // Sum-then-round, like ExpenseSnapshot: a caller comparing this against a
    // displayed total would otherwise see 334.55999999999995 vs 334.56.
    // A sum that overflows to Infinity must not reach `roundTo`.
    return total.isFinite ? total.roundTo(2) : 0;
  }

  Future<Map<String, double>> getExpensesByCategory() async {
    final all = await getAllExpenses();
    final byCategory = <String, double>{};
    for (final e in all) {
      // Trimming keeps a whitespace-only category from becoming its own
      // invisible bucket next to 'Other' (model getters already trim, and
      // AnalyticsService buckets on the trimmed value).
      final category = (e.category ?? '').trim();
      // 'Other' matches the expense UI's categoryDisplay and the provider's
      // fallback bucket.
      final cat = category.isEmpty ? 'Other' : category;
      final amount = e.amount;
      // Non-finite OCR amounts would make the whole category (and the total
      // that compares against it) non-finite.
      if (amount == null || !amount.isFinite) continue;
      byCategory[cat] = (byCategory[cat] ?? 0) + amount;
    }
    return byCategory;
  }

  Future<List<ExpenseItem>> getRecentExpenses({int limit = 10}) async {
    final models = await db.expenseModels.where().findAll();
    // Id-descending tie-break: `List.sort` leaves equal elements in whatever
    // order the table scan returned them, so two expenses created in the same
    // microsecond swapped places between refreshes. `take` also throws
    // ArgumentError on a negative count, so the limit is floored at zero.
    models.sort((a, b) {
      final byNewest = b.createdAt.compareTo(a.createdAt);
      return byNewest != 0 ? byNewest : b.id.compareTo(a.id);
    });
    return models.take(limit < 0 ? 0 : limit).map(_toItem).toList();
  }

  Future<void> deleteExpense(int id) async {
    await db.writeTxn(() => db.expenseModels.delete(id));
  }

  /// Moves the expense [id] into [category], trimmed. A missing row is a
  /// no-op rather than an error: the card can outlive a concurrent delete by
  /// one frame.
  Future<void> updateCategory(int id, String category) async {
    final trimmed = category.trim();
    if (trimmed.isEmpty) return;
    await db.writeTxn(() async {
      final model = await db.expenseModels.get(id);
      if (model == null) return;
      model.category = trimmed;
      await db.expenseModels.put(model);
    });
  }

  /// Total spent (sum of amounts) with effective expense date inside
  /// `[start, end]` (inclusive at day granularity, matching
  /// [AnalyticsService.totalAmount]). The Isar window is widened to whole
  /// days so a late-day timestamp is never dropped before the analytics
  /// filter gets to judge it.
  Future<double> getTotalForPeriod(DateTime start, DateTime end) async {
    final (windowStart, windowEnd) = periodQueryWindow(start, end);
    final models = await _modelsWithEffectiveDateBetween(
      windowStart,
      windowEnd,
    );
    return AnalyticsService.totalAmount(models, start: start, end: end);
  }

  /// Month-by-month spending totals between [from] and [to] (inclusive,
  /// month granularity, gaps filled with zero buckets).
  Future<List<MonthlyBucket>> getMonthlyBreakdown({
    required DateTime from,
    DateTime? to,
  }) async {
    final startMonth = AnalyticsService.monthStart(from);
    final endMonth = AnalyticsService.monthStart(to ?? DateTime.now());
    final (_, windowEnd) = monthQueryWindow(endMonth);
    final models = await _modelsWithEffectiveDateBetween(startMonth, windowEnd);
    return AnalyticsService.monthlyExpenseSeries(models, from: from, to: to);
  }

  /// Per-category totals with percentage shares, sorted by total desc.
  Future<List<CategoryBucket>> getCategoryTotals() async {
    final models = await db.expenseModels.where().findAll();
    return AnalyticsService.categoryShares(models);
  }

  /// Highest-volume merchants by total spend, sorted desc.
  Future<List<MerchantBucket>> getTopMerchants({int limit = 5}) async {
    final models = await db.expenseModels.where().findAll();
    return AnalyticsService.topMerchants(models, limit: limit);
  }

  /// Expenses whose effective date falls on the calendar day of [day],
  /// newest first.
  ///
  /// Reuses [periodQueryWindow] so the day window matches every other query
  /// in this repository (inclusive last microsecond, undated rows matched on
  /// `createdAt`).
  Future<List<ExpenseItem>> getExpensesForDay(DateTime day) async {
    final (windowStart, windowEnd) = periodQueryWindow(day, day);
    final models = await _modelsWithEffectiveDateBetween(
      windowStart,
      windowEnd,
    );
    models.sort((a, b) {
      final byNewest = b.createdAt.compareTo(a.createdAt);
      return byNewest != 0 ? byNewest : b.id.compareTo(a.id);
    });
    return models.map(_toItem).toList();
  }

  /// Largest single expense in the table, or `null` when there are none.
  ///
  /// Ties break on the newer row so the result is stable across refreshes
  /// (Isar returns rows in primary-key order, which is not meaningful here).
  Future<ExpenseItem?> getLargestExpense() async {
    final models = await db.expenseModels.where().findAll();
    ExpenseModel? best;
    for (final model in models) {
      final amount = model.amount;
      if (amount == null || !amount.isFinite || amount <= 0) continue;
      if (best == null ||
          amount > (best.amount ?? 0) ||
          (amount == best.amount && model.createdAt.isAfter(best.createdAt))) {
        best = model;
      }
    }
    return best == null ? null : _toItem(best);
  }

  /// Number of rows whose effective date falls inside `[start, end]`.
  ///
  /// Cheaper than [getExpensesForDay] when only a count is needed (e.g. a
  /// badge), and it shares the same window so the two never disagree.
  Future<int> countForPeriod(DateTime start, DateTime end) async {
    final (windowStart, windowEnd) = periodQueryWindow(start, end);
    final models = await _modelsWithEffectiveDateBetween(
      windowStart,
      windowEnd,
    );
    return models.length;
  }

  /// Expenses extracted from one screenshot (normally zero or one), newest
  /// first. Uses the `screenshotId` index so the detail screen does not scan
  /// the whole expense table.
  Future<List<ExpenseItem>> getExpensesForScreenshot(int screenshotId) async {
    final models = await db.expenseModels
        .filter()
        .screenshotIdEqualTo(screenshotId)
        .sortByCreatedAtDesc()
        .thenByIdDesc()
        .findAll();
    return models.map(_toItem).toList(growable: false);
  }

  /// Removes every expense extracted from the given screenshot.
  /// Returns the number of rows deleted.
  Future<int> deleteByScreenshotId(int screenshotId) async {
    return db.writeTxn(
      () => db.expenseModels
          .filter()
          .screenshotIdEqualTo(screenshotId)
          .deleteAll(),
    );
  }

  ExpenseItem _toItem(ExpenseModel model) {
    return ExpenseItem(
      id: model.id,
      screenshotId: model.screenshotId,
      amount: model.amount,
      merchant: model.merchant,
      expenseDate: model.expenseDate,
      category: model.category,
      description: model.description,
      createdAt: model.createdAt,
    );
  }

  /// Expenses for [month] grouped by category, descending by total, using the
  /// same effective-date rules as [getExpensesByMonth]. Lets the dashboard's
  /// month view render its breakdown without a second query per category.
  Future<Map<String, double>> getMonthCategoryTotals(DateTime month) async {
    final expenses = await getExpensesByMonth(month);
    final totals = <String, double>{};
    for (final expense in expenses) {
      final category = (expense.category ?? '').trim();
      final key = category.isEmpty ? 'Other' : category;
      final amount = expense.amount;
      if (amount == null || !amount.isFinite) continue;
      totals[key] = (totals[key] ?? 0) + amount;
    }
    final ordered = totals.entries.toList()
      ..sort((a, b) {
        final byTotal = b.value.compareTo(a.value);
        return byTotal != 0 ? byTotal : a.key.compareTo(b.key);
      });
    return {for (final entry in ordered) entry.key: entry.value.roundTo(2)};
  }

  /// Total spend in the calendar month containing [reference], rounded once.
  Future<double> getMonthTotal(DateTime reference) async {
    // getTotalForPeriod is inclusive at day granularity, so passing the first
    // day of the next month as the end used to count that whole day as part
    // of the previous month. Use the shared last-day window instead.
    final (start, end) = monthQueryWindow(reference);
    final total = await getTotalForPeriod(start, end);
    return total.roundTo(2);
  }
}
