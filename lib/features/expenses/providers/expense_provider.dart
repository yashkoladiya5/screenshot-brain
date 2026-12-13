import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/num_extensions.dart';
import '../models/expense_item.dart';
import '../repositories/expense_repository.dart';

final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  return ExpenseRepository();
});

/// Runs of whitespace (spaces, tabs, newlines) — OCR text carries both.
final RegExp _spaces = RegExp(r'\s+');

/// Normalizes a raw expense search query: trim, collapse whitespace,
/// lowercase for case-insensitive matching.
String normalizeExpenseQuery(String raw) =>
    raw.trim().toLowerCase().replaceAll(_spaces, ' ');

/// Immutable one-pass aggregation over the expense list.
///
/// Built from a single iteration so total, category breakdown and the
/// recent-N list never trigger separate database scans.
class ExpenseSnapshot {
  static const int recentLimit = 10;

  final List<ExpenseItem> expenses;
  final double total;
  final Map<String, double> byCategory;
  final List<ExpenseItem> recent;

  /// Sum of amounts whose expense date falls in the current calendar month.
  final double monthlyTotal;

  const ExpenseSnapshot._({
    required this.expenses,
    required this.total,
    required this.byCategory,
    required this.recent,
    required this.monthlyTotal,
  });

  factory ExpenseSnapshot.from(Iterable<ExpenseItem> source, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    double total = 0;
    double monthlyTotal = 0;
    final categoryTotals = <String, double>{};
    final items = <ExpenseItem>[];
    for (final expense in source) {
      items.add(expense);
      final rawAmount = expense.amount;
      // One non-finite amount would poison the total, the monthly total and
      // every category bucket derived from this single pass.
      final amount = rawAmount != null && rawAmount.isFinite ? rawAmount : 0.0;
      total += amount;
      // Same trimming the model getters and ExpenseRepository apply: a
      // whitespace-only label became its own invisible bucket here while the
      // dashboard chip rendered blank next to a real 'Other' row.
      final stored = (expense.category ?? '').trim();
      final category = stored.isEmpty ? 'Other' : stored;
      categoryTotals[category] = (categoryTotals[category] ?? 0) + amount;
      final date = expense.expenseDate ?? expense.createdAt;
      if (date.year == reference.year && date.month == reference.month) {
        monthlyTotal += amount;
      }
    }
    // Newest-first with an id-descending tie-break, so the order (and which
    // items survive the recent-N cutoff) never depends on repository row
    // order: `List.sort` leaves equal elements in input order, which is
    // whatever the database scan happened to return.
    items.sort((a, b) {
      final byNewest = b.createdAt.compareTo(a.createdAt);
      return byNewest != 0 ? byNewest : b.id.compareTo(a.id);
    });
    // Sum-then-round: each aggregate is rounded once, after summing, so
    // binary drift like 99.99*3 + 34.59 == 334.55999999999995 never leaks
    // into displayed money. Canonical map order (total desc, name asc) keeps
    // the breakdown deterministic for equal totals.
    final byCategory =
        categoryTotals.entries
            .map((entry) => MapEntry(entry.key, entry.value.roundTo(2)))
            .toList()
          ..sort((a, b) {
            final byTotal = b.value.compareTo(a.value);
            return byTotal != 0 ? byTotal : a.key.compareTo(b.key);
          });
    return ExpenseSnapshot._(
      expenses: List<ExpenseItem>.unmodifiable(items),
      total: total.roundTo(2),
      byCategory: Map<String, double>.unmodifiable({
        for (final entry in byCategory) entry.key: entry.value,
      }),
      recent: List<ExpenseItem>.unmodifiable(items.take(recentLimit)),
      monthlyTotal: monthlyTotal.roundTo(2),
    );
  }

  /// True when no expense row is stored.
  bool get isEmpty => expenses.isEmpty;

  /// True when at least one expense row is stored.
  bool get isNotEmpty => expenses.isNotEmpty;

  /// Number of stored expense rows.
  int get count => expenses.length;

  /// Average amount per stored expense; 0 when there are none.
  double get averageAmount {
    if (expenses.isEmpty) return 0;
    return (total / expenses.length).roundTo(2);
  }

  /// Share of the all-time total spent in the current month (0..1).
  double get monthlyShare {
    if (total <= 0) return 0;
    return (monthlyTotal / total).clamp(0.0, 1.0);
  }

  /// True when the current month has any spend recorded.
  bool get hasMonthlySpend => monthlyTotal > 0;

  /// The largest single category total, or null when nothing is recorded.
  ///
  /// Uses [categoryRows] so a category whose spend nets to zero (or a refund
  /// that went negative) is not presented as the top category.
  MapEntry<String, double>? get topCategory =>
      categoryRows.isEmpty ? null : categoryRows.first;

  /// The most recent expense, or null when the list is empty.
  ExpenseItem? get latest => recent.isEmpty ? null : recent.first;

  /// Categories with at least one expense, ordered by total spend (the same
  /// order [byCategory] already carries). Used by the breakdown list.
  List<MapEntry<String, double>> get categoryRows => [
    for (final entry in byCategory.entries)
      if (entry.value > 0) entry,
  ];

  /// The single most expensive expense, or null when nothing is recorded.
  ExpenseItem? get largestExpense {
    ExpenseItem? best;
    for (final expense in expenses) {
      if (!expense.hasAmount) continue;
      final amount = expense.amount!;
      if (best == null || amount > (best.amount ?? 0)) {
        best = expense;
      }
    }
    return best;
  }

  /// Average spend per day of the current month so far; 0 when the month has
  /// no spend. Guards against dividing on the first day (day 1 divides by 1).
  double get dailyAverageThisMonth {
    if (monthlyTotal <= 0) return 0;
    final day = DateTime.now().day.clamp(1, 31);
    return (monthlyTotal / day).roundTo(2);
  }

  /// A compact summary line for the dashboard hero: `₹4,320.00 across
  /// 6 expenses`. Uses the app's rupee formatting so it matches every other
  /// amount on the screen.
  String get summaryLine {
    if (expenses.isEmpty) return 'No expenses recorded yet';
    final noun = expenses.length == 1 ? 'expense' : 'expenses';
    return '${total.toIndianRupees()} across ${expenses.length} $noun';
  }

  /// Case-insensitive substring search over merchant / category / description.
  ///
  /// The item side is whitespace-collapsed the same way the query is: OCR
  /// writes merchants and notes with runs of spaces and newlines, so a row
  /// stored as 'Big  Basket' matched 'big basket' only by accident.
  List<ExpenseItem> search(String normalizedQuery) {
    if (normalizedQuery.isEmpty) return expenses;
    String field(String? value) =>
        value == null ? '' : value.toLowerCase().replaceAll(_spaces, ' ');
    final tokens = normalizedQuery
        .split(' ')
        .where((token) => token.isNotEmpty)
        .toList(growable: false);
    if (tokens.isEmpty) return expenses;
    return expenses
        .where((e) {
          // Search the rendered amount too: "249" or "₹249.50" should find the
          // row even though the stored value is a double. Joining the fields and
          // matching every token makes word order irrelevant ("outlet zomato"
          // finds "Zomato Outlet") instead of requiring the contiguous phrase.
          final haystack = [
            field(e.merchant),
            field(e.category),
            field(e.description),
            e.amount?.toStringAsFixed(2) ?? '',
            field(e.amountDisplay),
          ].join(' ');
          return tokens.every(haystack.contains);
        })
        .toList(growable: false);
  }
}

/// The single source of expense data: one backend scan shared by every
/// derived provider below (Riverpod deduplicates the in-flight future, so
/// concurrent watchers never cause duplicate scans).
/// Errors from the repository propagate as AsyncError instead of being
/// swallowed.
/// One calendar month of spend in the dashboard trend.
class MonthlySpend {
  final DateTime month;
  final double total;

  const MonthlySpend({required this.month, required this.total});
}

/// One merchant's aggregate over every stored expense.
class MerchantSpend {
  final String merchant;
  final double total;
  final int count;

  const MerchantSpend({
    required this.merchant,
    required this.total,
    required this.count,
  });
}

/// Dashboard-only aggregates derived from the one expense snapshot.
class ExpenseInsights {
  final List<MonthlySpend> monthly;
  final List<MerchantSpend> topMerchants;
  final double averageMonthly;

  const ExpenseInsights({
    required this.monthly,
    required this.topMerchants,
    required this.averageMonthly,
  });

  /// True when the trend has at least one month bucket to draw.
  bool get hasTrend => monthly.isNotEmpty;

  /// True when at least one merchant aggregate is available.
  bool get hasMerchants => topMerchants.isNotEmpty;

  /// Highest monthly total in the trend, or 0 when there is no data.
  ///
  /// The dashboard scales its bars against this; computing it here keeps the
  /// fold out of the widget build.
  double get peakMonthly {
    var peak = 0.0;
    for (final bucket in monthly) {
      if (bucket.total > peak) peak = bucket.total;
    }
    return peak;
  }

  /// Total spend across every month in the trend.
  double get trendTotal {
    var sum = 0.0;
    for (final bucket in monthly) {
      sum += bucket.total;
    }
    return sum.roundTo(2);
  }
}

/// Builds the monthly trend (last [months] calendar months, zero-filled) and
/// the top merchants from [expenses].
///
/// Merchant grouping is case/whitespace insensitive so OCR variants of the
/// same payee collapse into one row; the first spelling seen is displayed.
ExpenseInsights buildExpenseInsights(
  Iterable<ExpenseItem> expenses, {
  DateTime? now,
  int months = 6,
  int topMerchants = 5,
}) {
  final reference = now ?? DateTime.now();
  final safeMonths = months < 1 ? 1 : months;
  final currentMonth = DateTime(reference.year, reference.month);

  final monthTotals = <DateTime, double>{};
  for (var i = safeMonths - 1; i >= 0; i--) {
    monthTotals[DateTime(currentMonth.year, currentMonth.month - i)] = 0;
  }

  final merchantTotals = <String, MerchantSpend>{};
  for (final expense in expenses) {
    final rawAmount = expense.amount;
    final amount = rawAmount != null && rawAmount.isFinite ? rawAmount : 0.0;
    final date = expense.expenseDate ?? expense.createdAt;
    final month = DateTime(date.year, date.month);
    if (monthTotals.containsKey(month)) {
      monthTotals[month] = (monthTotals[month] ?? 0) + amount;
    }

    final rawMerchant = (expense.merchant ?? '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (rawMerchant.isEmpty) continue;
    final key = rawMerchant.toLowerCase();
    final existing = merchantTotals[key];
    merchantTotals[key] = MerchantSpend(
      merchant: existing?.merchant ?? rawMerchant,
      total: (existing?.total ?? 0) + amount,
      count: (existing?.count ?? 0) + 1,
    );
  }

  final monthly = [
    for (final entry in monthTotals.entries)
      MonthlySpend(month: entry.key, total: entry.value.roundTo(2)),
  ]..sort((a, b) => a.month.compareTo(b.month));

  final merchants = merchantTotals.values.toList()
    ..sort((a, b) {
      final byTotal = b.total.compareTo(a.total);
      return byTotal != 0 ? byTotal : a.merchant.compareTo(b.merchant);
    });
  final limit = topMerchants < 0 ? 0 : topMerchants;
  final total = monthly.fold<double>(0, (sum, bucket) => sum + bucket.total);
  final average = monthly.isEmpty ? 0.0 : total / monthly.length;

  return ExpenseInsights(
    monthly: List<MonthlySpend>.unmodifiable(monthly),
    topMerchants: List<MerchantSpend>.unmodifiable(merchants.take(limit)),
    averageMonthly: average.roundTo(2),
  );
}

final expenseListProvider = FutureProvider<List<ExpenseItem>>((ref) async {
  final repo = ref.read(expenseRepositoryProvider);
  return repo.getAllExpenses();
});

final expenseSnapshotProvider = FutureProvider<ExpenseSnapshot>((ref) async {
  final expenses = await ref.watch(expenseListProvider.future);
  return ExpenseSnapshot.from(expenses);
});

/// Monthly trend + top merchants, derived from the same single scan.
final expenseInsightsProvider = FutureProvider<ExpenseInsights>((ref) async {
  final snapshot = await ref.watch(expenseSnapshotProvider.future);
  return buildExpenseInsights(snapshot.expenses);
});

final expenseTotalProvider = FutureProvider<double>((ref) async {
  final snapshot = await ref.watch(expenseSnapshotProvider.future);
  return snapshot.total;
});

/// Total for the current calendar month, derived from the same snapshot.
final expenseMonthlyTotalProvider = FutureProvider<double>((ref) async {
  final snapshot = await ref.watch(expenseSnapshotProvider.future);
  return snapshot.monthlyTotal;
});

final expenseByCategoryProvider = FutureProvider<Map<String, double>>((
  ref,
) async {
  final snapshot = await ref.watch(expenseSnapshotProvider.future);
  return snapshot.byCategory;
});

/// Most recent [ExpenseSnapshot.recentLimit] expenses, derived from the same
/// snapshot instead of issuing its own scan.
final recentExpensesProvider = FutureProvider<List<ExpenseItem>>((ref) async {
  final snapshot = await ref.watch(expenseSnapshotProvider.future);
  return snapshot.recent;
});

/// Expenses linked to one screenshot, for the screenshot detail screen.
///
/// Auto-disposed: opening and closing a detail screen should not keep the
/// rows (or the query) alive.
final expensesForScreenshotProvider = FutureProvider.autoDispose
    .family<List<ExpenseItem>, int>((ref, screenshotId) async {
      final repository = ref.watch(expenseRepositoryProvider);
      return repository.getExpensesForScreenshot(screenshotId);
    });

final expenseSearchQueryProvider = StateProvider<String>((ref) => '');

/// Filters the shared snapshot in memory, so keystrokes no longer hit the
/// database per character.
final expenseSearchResultsProvider = FutureProvider<List<ExpenseItem>>((
  ref,
) async {
  final query = ref.watch(expenseSearchQueryProvider);
  final normalized = normalizeExpenseQuery(query);
  final snapshot = await ref.watch(expenseSnapshotProvider.future);
  return snapshot.search(normalized);
});
