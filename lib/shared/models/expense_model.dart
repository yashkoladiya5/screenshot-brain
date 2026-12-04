import 'package:isar/isar.dart';

part 'expense_model.g.dart';

@collection
class ExpenseModel {
  Id id = Isar.autoIncrement;
  late int screenshotId;
  double? amount;
  String? merchant;
  DateTime? expenseDate;
  String? category;
  String? description;
  late DateTime createdAt;

  /// True when the row carries a usable amount (positive and finite).
  bool get hasAmount => amount != null && amount!.isFinite && amount! > 0;

  /// Amount or `0` — lets aggregation code skip null checks.
  double get safeAmount => hasAmount ? amount! : 0;

  /// Merchant trimmed for display, falling back to the description and then
  /// to a neutral label so list rows never render an empty title.
  String get displayMerchant {
    final name = merchant?.trim();
    if (name != null && name.isNotEmpty) return name;
    final note = description?.trim();
    if (note != null && note.isNotEmpty) return note;
    return 'Unknown merchant';
  }

  /// Category trimmed, or `'Other'` when the extractor found none.
  String get displayCategory {
    final value = category?.trim();
    return value == null || value.isEmpty ? 'Other' : value;
  }

  /// True when the expense falls inside the calendar month of [reference].
  bool isInMonthOf(DateTime reference) {
    final date = expenseDate;
    if (date == null) return false;
    return date.year == reference.year && date.month == reference.month;
  }

  /// True when the expense was recorded on the same calendar day as [other].
  bool isOnSameDayAs(DateTime other) {
    final date = expenseDate;
    if (date == null) return false;
    return date.year == other.year &&
        date.month == other.month &&
        date.day == other.day;
  }
}

/// Read helpers over a list of stored expenses.
extension ExpenseModelBatch on Iterable<ExpenseModel> {
  /// Sum of amounts ignoring rows without a value.
  double get amountTotal {
    var total = 0.0;
    for (final row in this) {
      total += row.amount ?? 0;
    }
    return total;
  }

  /// The rows dated in [month] (by effective date), newest first.
  List<ExpenseModel> inMonth(DateTime month) {
    final matches = [
      for (final row in this)
        if ((row.expenseDate ?? row.createdAt).year == month.year &&
            (row.expenseDate ?? row.createdAt).month == month.month)
          row,
    ];
    matches.sort(
      (a, b) => (b.expenseDate ?? b.createdAt).compareTo(
        a.expenseDate ?? a.createdAt,
      ),
    );
    return matches;
  }
}
