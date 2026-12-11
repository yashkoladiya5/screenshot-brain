import '../core/utils/date_extensions.dart';
import '../shared/models/expense_model.dart';
import '../shared/models/screenshot_model.dart';

/// A single month in a time series.
///
/// [month] is always normalized to the first day of the month at midnight
/// (local time). [total] is unused (0.0) for count-only series such as
/// screenshot uploads.
class MonthlyBucket {
  final DateTime month;
  final int count;
  final double total;

  const MonthlyBucket({
    required this.month,
    required this.count,
    this.total = 0.0,
  });

  /// True when the bucket has no expenses/screenshots.
  bool get isEmpty => count == 0 && total == 0;

  /// Average amount per entry in this month (0.0 when empty).
  double get average {
    if (count <= 0 || !total.isFinite) return 0.0;
    return total / count;
  }

  String get monthKey =>
      '${month.year.toString().padLeft(4, '0')}-'
      '${month.month.toString().padLeft(2, '0')}';

  /// Short axis label for charts, e.g. `Jan` or `Jan 25` when [withYear].
  ///
  /// Built from a fixed month-name table rather than `DateFormat` so chart
  /// axes do not change width with the device locale.
  String axisLabel({bool withYear = false}) {
    const names = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final name = names[(month.month - 1).clamp(0, 11)];
    if (!withYear) return name;
    return '$name ${(month.year % 100).toString().padLeft(2, '0')}';
  }

  /// True when this bucket's total is strictly greater than [other]'s.
  bool isHigherThan(MonthlyBucket other) => total > other.total;

  @override
  String toString() =>
      'MonthlyBucket(month: $monthKey, count: $count, total: $total)';
}

/// Aggregated spending for one category, with its share of the grand total.
class CategoryBucket {
  final String category;
  final double total;
  final int count;

  /// Percentage of the grand total, rounded to two decimals.
  /// Always 0.0 when the grand total is zero or negative.
  final double percentage;

  const CategoryBucket({
    required this.category,
    required this.total,
    required this.count,
    required this.percentage,
  });

  /// Average amount per expense in this category (0.0 when empty).
  double get average {
    if (count <= 0 || !total.isFinite) return 0.0;
    return total / count;
  }

  /// Share formatted for a donut legend, e.g. `12.5%`.
  ///
  /// A non-finite share (legacy rows with NaN totals) renders as `0%` rather
  /// than `NaN%` in the legend.
  String get percentageLabel {
    if (!percentage.isFinite) return '0%';
    final rounded = (percentage * 10).roundToDouble() / 10;
    final text = rounded == rounded.roundToDouble()
        ? rounded.toStringAsFixed(0)
        : rounded.toStringAsFixed(1);
    return '$text%';
  }

  /// True when this category accounts for at least [threshold] percent of the
  /// grand total. Used to fold the long tail of tiny slices into "Other".
  bool isAtLeast(double threshold) => percentage >= threshold;

  /// True when the bucket has any spending recorded.
  bool get hasSpending => total > 0;

  @override
  String toString() =>
      'CategoryBucket(category: $category, total: $total, count: $count, '
      'percentage: $percentage)';
}

/// Aggregated spending for one merchant.
class MerchantBucket {
  final String merchant;
  final double total;
  final int count;

  const MerchantBucket({
    required this.merchant,
    required this.total,
    required this.count,
  });

  /// Average ticket size at this merchant (0.0 when empty).
  double get average {
    if (count <= 0 || !total.isFinite) return 0.0;
    return total / count;
  }

  /// True when the merchant was visited more than once, i.e. a repeat
  /// merchant rather than a one-off purchase.
  bool get isRepeat => count > 1;

  /// A one-line merchant row subtitle: `4 visits · avg ₹320.00`.
  String get rowSubtitle {
    final visits = count == 1 ? '1 visit' : '$count visits';
    return '$visits · avg ₹${average.toStringAsFixed(2)}';
  }

  @override
  String toString() =>
      'MerchantBucket(merchant: $merchant, total: $total, count: $count)';
}

/// Streak and day-average statistics over an expense list.
class StreakStats {
  /// Consecutive calendar days (ending at the reference day, or the day
  /// before it) that each contain at least one expense.
  final int currentStreak;

  /// Longest run of consecutive spending days across the whole dataset.
  final int longestStreak;

  /// Number of distinct calendar days that contain at least one expense.
  final int spendingDays;

  /// Total amount divided by [spendingDays] (0.0 when there are none).
  final double averagePerSpendingDay;

  /// Total amount divided by the calendar span (first .. last spending
  /// day, inclusive). 0.0 when there are no expenses.
  final double averagePerCalendarDay;

  const StreakStats({
    required this.currentStreak,
    required this.longestStreak,
    required this.spendingDays,
    required this.averagePerSpendingDay,
    required this.averagePerCalendarDay,
  });

  /// True when the user has spent on at least one day.
  bool get hasSpending => spendingDays > 0;

  /// True when today (or yesterday) continues a spending run.
  bool get isStreakActive => currentStreak > 0;

  @override
  String toString() =>
      'StreakStats(current: $currentStreak, longest: $longestStreak, '
      'spendingDays: $spendingDays, avgPerSpendingDay: '
      '$averagePerSpendingDay, avgPerCalendarDay: $averagePerCalendarDay)';
}

/// Pure, side-effect-free aggregation helpers over in-memory model lists.
///
/// Everything here is unit-testable without Isar, plugins or the filesystem.
/// Repositories fetch raw models and delegate the math to this service so
/// the same logic is reusable from providers and dashboards later.
class AnalyticsService {
  AnalyticsService._();

  static const String uncategorizedLabel = 'Uncategorized';
  static const String unknownMerchantLabel = 'Unknown';

  /// Effective date of an expense: [ExpenseModel.expenseDate] when set,
  /// otherwise the row creation time.
  static DateTime expenseDateOf(ExpenseModel expense) =>
      expense.expenseDate ?? expense.createdAt;

  /// Effective amount of an expense (null and non-finite treated as 0.0).
  ///
  /// Every aggregate in this service funnels through this getter, so one
  /// NaN/Infinity parsed by OCR used to poison totals, percentages, streaks
  /// and chart buckets at once. Centralizing the guard keeps all of them
  /// finite without repeating the check at each call site.
  static double expenseAmountOf(ExpenseModel expense) {
    final amount = expense.amount;
    return amount != null && amount.isFinite ? amount : 0.0;
  }

  /// The highest single expense amount in [expenses]; 0.0 when none.
  static double largestAmount(List<ExpenseModel> expenses) {
    var largest = 0.0;
    for (final expense in expenses) {
      final amount = expenseAmountOf(expense);
      if (amount > largest) largest = amount;
    }
    return roundTo2(largest);
  }

  /// Total spend per expense category, descending. Blank categories fold
  /// into [uncategorizedLabel], matching the dashboard buckets.
  static Map<String, double> spendByCategory(List<ExpenseModel> expenses) {
    final totals = <String, double>{};
    for (final expense in expenses) {
      final raw = (expense.category ?? '').trim();
      final key = raw.isEmpty ? uncategorizedLabel : raw;
      totals[key] = (totals[key] ?? 0) + expenseAmountOf(expense);
    }
    final entries = totals.entries.toList()
      ..sort((a, b) {
        final byTotal = b.value.compareTo(a.value);
        return byTotal != 0 ? byTotal : a.key.compareTo(b.key);
      });
    return {for (final entry in entries) entry.key: roundTo2(entry.value)};
  }

  /// The busiest calendar weekday (1 = Mon .. 7 = Sun) by number of
  /// expenses, or null when there are none. Ties resolve to the earlier
  /// weekday in the week.
  static int? busiestWeekday(List<ExpenseModel> expenses) {
    if (expenses.isEmpty) return null;
    final counts = List<int>.filled(7, 0);
    for (final expense in expenses) {
      final weekday = expenseDateOf(expense).weekday;
      counts[weekday - 1]++;
    }
    var best = 0;
    for (var i = 1; i < 7; i++) {
      if (counts[i] > counts[best]) best = i;
    }
    return best + 1;
  }

  /// Sum of expense amounts, optionally restricted to `[start, end]`
  /// (inclusive, compared at day granularity on the effective expense
  /// date). Rounded to two decimals once, after summing, so currency
  /// totals never carry binary float artifacts.
  static double totalAmount(
    List<ExpenseModel> expenses, {
    DateTime? start,
    DateTime? end,
  }) {
    final startDay = start == null ? null : dateOnly(start);
    final endDay = end == null ? null : dateOnly(end);
    double total = 0;
    for (final e in expenses) {
      final day = dateOnly(expenseDateOf(e));
      if (startDay != null && day.isBefore(startDay)) continue;
      if (endDay != null && day.isAfter(endDay)) continue;
      total += expenseAmountOf(e);
    }
    return roundTo2(total);
  }

  /// Month-by-month expense series between [from] and [to] (inclusive,
  /// month granularity). Months without expenses are filled with zero
  /// buckets so dashboards never show gaps.
  static List<MonthlyBucket> monthlyExpenseSeries(
    List<ExpenseModel> expenses, {
    required DateTime from,
    DateTime? to,
  }) {
    return _monthlySeries(
      expenses.map((e) {
        final d = expenseDateOf(e);
        return (d, expenseAmountOf(e));
      }).toList(),
      from: from,
      to: to,
    );
  }

  /// Month-by-month screenshot upload counts between [from] and [to]
  /// (inclusive, month granularity), gaps filled with zero buckets.
  static List<MonthlyBucket> monthlyScreenshotSeries(
    List<ScreenshotModel> screenshots, {
    required DateTime from,
    DateTime? to,
  }) {
    return _monthlySeries(
      screenshots.map((s) => (s.createdAt, 0.0)).toList(),
      from: from,
      to: to,
    );
  }

  static List<MonthlyBucket> _monthlySeries(
    List<(DateTime, double)> entries, {
    required DateTime from,
    DateTime? to,
  }) {
    final startMonth = monthStart(from);
    final endMonth = monthStart(to ?? DateTime.now());
    if (endMonth.isBefore(startMonth)) return const [];

    final counts = <DateTime, int>{};
    final totals = <DateTime, double>{};
    var cursor = startMonth;
    while (!cursor.isAfter(endMonth)) {
      counts[cursor] = 0;
      totals[cursor] = 0.0;
      cursor = nextMonth(cursor);
    }

    for (final (date, amount) in entries) {
      final month = monthStart(date);
      if (month.isBefore(startMonth) || month.isAfter(endMonth)) continue;
      counts[month] = counts[month]! + 1;
      totals[month] = totals[month]! + amount;
    }

    final result = <MonthlyBucket>[];
    for (final m in counts.keys.toList()..sort()) {
      // Round once when emitting the bucket so summed float artifacts
      // (e.g. 0.1 + 0.2) never reach chart tooltips or display totals.
      result.add(
        MonthlyBucket(month: m, count: counts[m]!, total: roundTo2(totals[m]!)),
      );
    }
    return result;
  }

  /// Per-category totals with percentage shares of the grand total,
  /// sorted by total descending. Shares are rounded to two decimals via a
  /// largest-remainder apportionment (ties broken deterministically by
  /// category name) so they always sum to exactly 100.00 when the grand
  /// total is positive; when it is zero or negative every share is 0.0.
  static List<CategoryBucket> categoryShares(List<ExpenseModel> expenses) {
    final totals = <String, double>{};
    final counts = <String, int>{};
    for (final e in expenses) {
      final cat = _categoryOf(e);
      totals[cat] = (totals[cat] ?? 0) + expenseAmountOf(e);
      counts[cat] = (counts[cat] ?? 0) + 1;
    }

    double grandTotal = 0;
    for (final t in totals.values) {
      grandTotal += t;
    }
    final hasPositiveBase = grandTotal > 0;

    // Exact percentages can repeat (1/3 = 33.333…); rounding each bucket
    // independently made the shares drift apart from 100 % (99.99 % or
    // 100.01 % on the donut chart). Apportion whole hundredths of a
    // percent with the largest-remainder method instead: floor every
    // share, then hand the leftover hundredths to the largest remainders,
    // breaking remainder ties by category name so the result never
    // depends on input order.
    final shareUnits = <String, int>{};
    if (hasPositiveBase) {
      final remainders = <String, double>{};
      var allocated = 0;
      for (final entry in totals.entries) {
        final exact = entry.value / grandTotal * 10000;
        final floored = exact.floor();
        shareUnits[entry.key] = floored;
        remainders[entry.key] = exact - floored;
        allocated += floored;
      }
      var leftover = 10000 - allocated;
      if (leftover > 0) {
        final byRemainder = shareUnits.keys.toList()
          ..sort((a, b) {
            final byRem = remainders[b]!.compareTo(remainders[a]!);
            return byRem != 0 ? byRem : a.compareTo(b);
          });
        for (final key in byRemainder) {
          if (leftover <= 0) break;
          shareUnits[key] = shareUnits[key]! + 1;
          leftover--;
        }
      }
    }

    final buckets =
        totals.entries.map((entry) {
          final percentage = hasPositiveBase
              ? shareUnits[entry.key]! / 100.0
              : 0.0;
          return CategoryBucket(
            category: entry.key,
            total: roundTo2(entry.value),
            count: counts[entry.key]!,
            percentage: percentage,
          );
        }).toList()..sort((a, b) {
          final byTotal = b.total.compareTo(a.total);
          return byTotal != 0 ? byTotal : a.category.compareTo(b.category);
        });
    return buckets;
  }

  /// Largest single expense, or null when the list is empty. Ties resolve
  /// to the earliest effective date so the result is deterministic.
  static ExpenseModel? largestExpense(List<ExpenseModel> expenses) {
    ExpenseModel? best;
    for (final e in expenses) {
      if (best == null) {
        best = e;
        continue;
      }
      final amount = expenseAmountOf(e);
      final bestAmount = expenseAmountOf(best);
      if (amount > bestAmount) {
        best = e;
      } else if (amount == bestAmount &&
          expenseDateOf(e).isBefore(expenseDateOf(best))) {
        best = e;
      }
    }
    return best;
  }

  /// Number of expenses whose effective date falls inside `[start, end]`
  /// (inclusive, day granularity). Null bounds are unbounded.
  static int countInRange(
    List<ExpenseModel> expenses, {
    DateTime? start,
    DateTime? end,
  }) {
    final startDay = start == null ? null : dateOnly(start);
    final endDay = end == null ? null : dateOnly(end);
    var count = 0;
    for (final e in expenses) {
      final day = dateOnly(expenseDateOf(e));
      if (startDay != null && day.isBefore(startDay)) continue;
      if (endDay != null && day.isAfter(endDay)) continue;
      count++;
    }
    return count;
  }

  /// Merchant totals sorted by amount descending, capped at [limit].
  static List<MerchantBucket> topMerchants(
    List<ExpenseModel> expenses, {
    int limit = 5,
  }) {
    if (limit <= 0) return const [];
    final totals = <String, double>{};
    final counts = <String, int>{};
    for (final e in expenses) {
      final merchant = _merchantOf(e);
      totals[merchant] = (totals[merchant] ?? 0) + expenseAmountOf(e);
      counts[merchant] = (counts[merchant] ?? 0) + 1;
    }
    final buckets =
        totals.entries.map((entry) {
          return MerchantBucket(
            merchant: entry.key,
            total: roundTo2(entry.value),
            count: counts[entry.key]!,
          );
        }).toList()..sort((a, b) {
          final byTotal = b.total.compareTo(a.total);
          return byTotal != 0 ? byTotal : a.merchant.compareTo(b.merchant);
        });
    return buckets.take(limit).toList();
  }

  /// Streak and day-average statistics.
  ///
  /// The current streak anchors at [referenceDate] (default: today) when
  /// that day has spending, otherwise at the day before it (grace of one
  /// day) and falls back to 0 when neither day has spending.
  static StreakStats spendingStreaks(
    List<ExpenseModel> expenses, {
    DateTime? referenceDate,
  }) {
    if (expenses.isEmpty) {
      return const StreakStats(
        currentStreak: 0,
        longestStreak: 0,
        spendingDays: 0,
        averagePerSpendingDay: 0.0,
        averagePerCalendarDay: 0.0,
      );
    }

    final dayAmounts = <DateTime, double>{};
    for (final e in expenses) {
      final day = dateOnly(expenseDateOf(e));
      dayAmounts[day] = (dayAmounts[day] ?? 0) + expenseAmountOf(e);
    }

    final days = dayAmounts.keys.toList()..sort();
    final total = dayAmounts.values.fold<double>(0, (sum, v) => sum + v);

    int longest = 1;
    int run = 1;
    for (var i = 1; i < days.length; i++) {
      // Calendar adjacency, not 24 elapsed hours: `days` holds local
      // midnights, so a spring-forward gap makes the step 23 h and
      // `Duration.inDays` truncates that to 0, splitting one spending run
      // into two short ones on exactly the day the user kept spending.
      if (days[i].dayOffsetFrom(days[i - 1]) == 1) {
        run++;
        if (run > longest) longest = run;
      } else {
        run = 1;
      }
    }

    final reference = dateOnly(referenceDate ?? DateTime.now());
    DateTime? anchor;
    if (dayAmounts.containsKey(reference)) {
      anchor = reference;
    } else {
      // Step by calendar fields (same construction as the `dateOnly` keys in
      // `dayAmounts`): subtracting 24 real hours from a local midnight lands
      // on 23:00/01:00 across a DST boundary, and that instant is never a
      // map key, so the one-day grace silently disappeared.
      final yesterday = DateTime(
        reference.year,
        reference.month,
        reference.day - 1,
      );
      if (dayAmounts.containsKey(yesterday)) anchor = yesterday;
    }
    int current = 0;
    if (anchor != null) {
      var cursor = anchor;
      while (dayAmounts.containsKey(cursor)) {
        current++;
        cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
      }
    }

    // Calendar span, not the midnight-to-midnight duration: a span containing
    // a spring-forward loses an hour and `inDays` floors it down, which both
    // shortened the reported span and inflated the per-day average.
    final spanDays = days.last.dayOffsetFrom(days.first) + 1; // >= 1

    return StreakStats(
      currentStreak: current,
      longestStreak: longest,
      spendingDays: days.length,
      averagePerSpendingDay: roundTo2(total / days.length),
      averagePerCalendarDay: roundTo2(total / spanDays),
    );
  }

  static String _categoryOf(ExpenseModel e) {
    final cat = e.category?.trim();
    return (cat == null || cat.isEmpty) ? uncategorizedLabel : cat;
  }

  static String _merchantOf(ExpenseModel e) {
    final m = e.merchant?.trim();
    return (m == null || m.isEmpty) ? unknownMerchantLabel : m;
  }

  /// First day of the month at midnight (local).
  static DateTime monthStart(DateTime date) =>
      DateTime(date.year, date.month, 1);

  /// First day of the next month at midnight (local).
  static DateTime nextMonth(DateTime monthStart) =>
      DateTime(monthStart.year, monthStart.month + 1, 1);

  /// Midnight at the start of the given day (local).
  static DateTime dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Round to two decimals (also used by repositories for display totals).
  ///
  /// `roundToDouble()` throws on NaN/Infinity; aggregates from corrupted
  /// legacy rows must degrade to 0 instead of crashing a dashboard.
  static double roundTo2(num value) {
    if (!value.isFinite) return 0;
    return (value * 100).roundToDouble() / 100;
  }
}

/// Aggregation helpers over analytics buckets for dashboard summaries.
extension AnalyticsBucketSummaries on List<MonthlyBucket> {
  /// The bucket with the highest total, or null when every bucket is empty.
  MonthlyBucket? get peakMonth {
    MonthlyBucket? best;
    for (final bucket in this) {
      if (bucket.isEmpty) continue;
      if (best == null || bucket.total > best.total) best = bucket;
    }
    return best;
  }

  /// Total amount across every bucket.
  double get grandTotal {
    var total = 0.0;
    for (final bucket in this) {
      total += bucket.total;
    }
    return total;
  }

  /// True when at least one bucket carries a non-zero total.
  bool get hasAnySpend => any((bucket) => !bucket.isEmpty);
}

/// Chart-axis helpers over monthly buckets.
extension MonthlyBucketSeries on List<MonthlyBucket> {
  /// The largest single-bucket total, for scaling bar heights.
  double get maxTotal {
    var largest = 0.0;
    for (final bucket in this) {
      if (bucket.total > largest) largest = bucket.total;
    }
    return largest;
  }

  /// 0..1 bar ratio for [bucket] relative to [maxTotal]; 0 when flat.
  double ratioFor(MonthlyBucket bucket) {
    final max = maxTotal;
    if (max <= 0) return 0;
    return (bucket.total / max).clamp(0.0, 1.0);
  }

  /// The newest non-empty bucket label (`Oct 2025`), or null when empty.
  String? get lastActiveLabel {
    for (final bucket in reversed) {
      if (!bucket.isEmpty) return bucket.monthKey;
    }
    return null;
  }
}
