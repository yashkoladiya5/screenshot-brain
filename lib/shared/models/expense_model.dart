import 'package:isar/isar.dart';

part 'expense_model.g.dart';

/// Isar collection row for one extracted expense, linked to its source
/// screenshot by [screenshotId] (no Isar backlink — callers cascade deletes).
///
/// Amount reads are NaN/infinity-safe and display helpers fall back for blank
/// merchant/category values so list rows always render a usable label.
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

  /// The date the expense is bucketed under: the extracted date when present,
  /// otherwise the row's creation date. Matches [ExpenseModelBatch.inMonth],
  /// which already falls back to `createdAt`.
  DateTime get effectiveDate => expenseDate ?? createdAt;

  /// True when the expense falls inside the calendar month of [reference].
  bool isInMonthOf(DateTime reference) {
    final date = effectiveDate;
    return date.year == reference.year && date.month == reference.month;
  }

  /// True when the expense was recorded on the same calendar day as [other].
  bool isOnSameDayAs(DateTime other) {
    final date = effectiveDate;
    return date.year == other.year &&
        date.month == other.month &&
        date.day == other.day;
  }
}

/// Read helpers over a list of stored expenses.
extension ExpenseModelBatch on Iterable<ExpenseModel> {
  /// Sum of amounts ignoring rows without a value and non-finite values.
  ///
  /// OCR can produce NaN/Infinity in pathological cases; letting one into the
  /// fold poisoned every dashboard total that reads this getter.
  double get amountTotal {
    var total = 0.0;
    for (final row in this) {
      final amount = row.amount;
      if (amount != null && amount.isFinite) total += amount;
    }
    // Pathological OCR magnitudes can overflow the double sum to Infinity;
    // callers format this total, and no currency formatter handles Infinity.
    return total.isFinite ? total : 0;
  }

  /// The rows dated in [month] (by effective date), newest first.
  List<ExpenseModel> inMonth(DateTime month) {
    final matches = [
      for (final row in this)
        if (row.effectiveDate.year == month.year &&
            row.effectiveDate.month == month.month)
          row,
    ];
    matches.sort((a, b) {
      final byDate = b.effectiveDate.compareTo(a.effectiveDate);
      // Id tie-break keeps equal-date rows deterministic across queries.
      return byDate != 0 ? byDate : b.id.compareTo(a.id);
    });
    return matches;
  }
}
