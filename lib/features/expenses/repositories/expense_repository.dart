import 'package:isar/isar.dart';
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

}
