import 'package:intl/intl.dart';

import '../../../core/utils/date_extensions.dart';
import '../../../shared/models/expense_item.dart'
    show kExpenseCurrencyLocale, kExpenseCurrencySymbol;

/// Money is displayed in the app's declared currency presentation
/// (`en_IN` lakh/crore grouping with a ₹ symbol, the standard owned by
/// shared/models/expense_item.dart). Without an explicit locale Intl falls
/// back to the device locale, so the same ₹129900 expense rendered as
/// '₹129.900,00' on a German device — and comma-grouped even on en_US ones —
/// while the shared model and validators only ever speak '₹1,29,900.00'.
final NumberFormat _rupeeFormat = NumberFormat.currency(
  locale: kExpenseCurrencyLocale,
  symbol: kExpenseCurrencySymbol,
  decimalDigits: 2,
);

class ExpenseItem {
  final int id;
  final int screenshotId;
  final double? amount;
  final String? merchant;
  final DateTime? expenseDate;
  final String? category;
  final String? description;
  final DateTime createdAt;

  const ExpenseItem({
    required this.id,
    required this.screenshotId,
    this.amount,
    this.merchant,
    this.expenseDate,
    this.category,
    this.description,
    required this.createdAt,
  });

  String get amountDisplay {
    final value = amount;
    if (value == null || !value.isFinite) return 'N/A';
    return _rupeeFormat.format(value);
  }

  /// Merchant name, trimmed; 'Unknown' for null AND blank values — rows
  /// written by the extractor can carry `merchant: ''`, which `?? 'Unknown'`
  /// at the call site rendered as an empty title. Mirrors
  /// `AnalyticsService.unknownMerchantLabel`.
  String get merchantDisplay {
    final trimmed = (merchant ?? '').trim();
    return trimmed.isEmpty ? 'Unknown' : trimmed;
  }

  /// Spend label, trimmed; blank or whitespace-only categories fold into
  /// 'Other' so the row chip agrees with the `ExpenseSnapshot.byCategory`
  /// bucket the same expense is counted under on the same screen.
  String get categoryDisplay {
    final trimmed = (category ?? '').trim();
    return trimmed.isEmpty ? 'Other' : trimmed;
  }

  /// Lowercased, whitespace-collapsed haystack for the in-memory expense
  /// search. Centralising it keeps merchant/category/description matching
  /// consistent and lets a multi-word query match text that OCR wrapped
  /// across lines.
  String get searchHaystack => [
    merchant ?? '',
    category ?? '',
    description ?? '',
  ].join(' ').toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  String get dateDisplay {
    final date = expenseDate;
    if (date == null) return 'N/A';
    // Shared extension pins the month names to the app label locale; the
    // locale-less `DateFormat('dd MMM yyyy')` translated them per device.
    return date.formatted;
  }

  String get monthLabel {
    final date = expenseDate;
    if (date == null) return '';
    return date.monthYear;
  }

  /// True when the row carries a usable positive amount.
  ///
  /// Infinity is positive but not usable: `roundedAmount` would throw
  /// `UnsupportedError` on it and totals would become non-finite.
  bool get hasAmount {
    final value = amount;
    return value != null && value.isFinite && value > 0;
  }

  /// Amount rounded to whole currency units, or null when absent. Used by
  /// chart labels that must not show paise.
  int? get roundedAmount => hasAmount ? amount!.round() : null;

  /// The date the expense should be bucketed under: the extracted expense
  /// date when present, otherwise the row's creation date. Never null, so
  /// grouping code does not need a fallback branch.
  DateTime get effectiveDate => expenseDate ?? createdAt;

  /// True when the expense falls in the same calendar month as [reference].
  bool isInMonthOf(DateTime reference) {
    final date = effectiveDate;
    return date.year == reference.year && date.month == reference.month;
  }

  /// True when the expense falls on the same calendar day as [reference].
  bool isOnDayOf(DateTime reference) {
    final date = effectiveDate;
    return date.year == reference.year &&
        date.month == reference.month &&
        date.day == reference.day;
  }

  /// Short one-line summary for list tiles: merchant plus amount.
  String get summaryLine =>
      hasAmount ? '$merchantDisplay · $amountDisplay' : merchantDisplay;

  /// Description with surrounding whitespace removed, or null when blank.
  ///
  /// The extractor writes `description: ''` for receipts it could not read,
  /// which rendered as an empty subtitle line under the merchant.
  String? get trimmedDescription {
    final trimmed = (description ?? '').trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// True when the row has a description worth rendering.
  bool get hasDescription => trimmedDescription != null;

  /// Amount as a plain two-decimal string without the currency symbol, for
  /// CSV cells and clipboard copies where the symbol would break parsing.
  String get amountPlain => hasAmount ? amount!.toStringAsFixed(2) : '';

  /// True when the expense is dated (an extracted date, not the fallback
  /// creation date). Callers use this to mark inferred dates in the UI.
  bool get hasExplicitDate => expenseDate != null;

  /// A share (0..1) of [total] this expense accounts for; 0 when [total] is
  /// not positive so chart segments never divide by zero.
  ///
  /// Non-finite totals are treated like zero: a NaN total made every share
  /// NaN, which then asserted inside pie/bar geometry.
  double shareOf(double total) {
    if (!total.isFinite || total <= 0 || !hasAmount) return 0;
    return (amount! / total).clamp(0.0, 1.0);
  }

  /// True when the merchant name looks auto-extracted (contains a digit or
  /// is entirely upper-case bank noise), so the UI can show an "edit" nudge.
  bool get merchantNeedsReview {
    final name = merchantDisplay;
    if (name == 'Unknown') return true;
    if (RegExp(r'\d').hasMatch(name)) return true;
    return name == name.toUpperCase() && name.length > 12;
  }

  /// A compact "5 days ago"-style age label for the row footer.
  String get ageDisplay => effectiveDate.toRelativeString();

  /// Copy with selected fields replaced; used by optimistic list updates.
  ///
  /// Nullable fields keep their current value when omitted. Use the matching
  /// `clear*` flag to remove one (clearing an OCR-guessed merchant or date is
  /// a real edit the screens need, and `copyWith(merchant: null)` cannot
  /// express it without erasing the distinction from "unchanged").
  ExpenseItem copyWith({
    double? amount,
    String? merchant,
    DateTime? expenseDate,
    String? category,
    String? description,
    bool clearAmount = false,
    bool clearMerchant = false,
    bool clearExpenseDate = false,
    bool clearCategory = false,
    bool clearDescription = false,
  }) {
    return ExpenseItem(
      id: id,
      screenshotId: screenshotId,
      amount: clearAmount ? null : (amount ?? this.amount),
      merchant: clearMerchant ? null : (merchant ?? this.merchant),
      expenseDate: clearExpenseDate ? null : (expenseDate ?? this.expenseDate),
      category: clearCategory ? null : (category ?? this.category),
      description: clearDescription ? null : (description ?? this.description),
      createdAt: createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExpenseItem &&
          other.id == id &&
          other.screenshotId == screenshotId &&
          other.amount == amount &&
          other.merchant == merchant &&
          other.expenseDate == expenseDate &&
          other.category == category &&
          other.description == description &&
          other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(
    id,
    screenshotId,
    amount,
    merchant,
    expenseDate,
    category,
    description,
    createdAt,
  );
}

/// Selection and bulk-action helpers over a list of expense rows.
extension ExpenseSpreadsheetTools on List<ExpenseItem> {
  /// The total `amountDisplay`-independent sum for selected ids.
  ///
  /// Non-finite amounts are skipped: one NaN row selected alongside real
  /// expenses used to make the whole bulk-action total NaN, which then
  /// rendered as an unformattable currency string.
  double totalForIds(Set<int> ids) {
    var total = 0.0;
    for (final expense in this) {
      if (!ids.contains(expense.id)) continue;
      final amount = expense.amount;
      if (amount != null && amount.isFinite) total += amount;
    }
    return total;
  }

  /// Rows whose amount is missing, for the "needs review" filter chip.
  List<ExpenseItem> get missingAmounts => [
    for (final expense in this)
      if (!expense.hasAmount) expense,
  ];

  /// The busiest category by row count, or null when empty.
  String? get mostFrequentCategory {
    final counts = <String, int>{};
    for (final expense in this) {
      counts[expense.categoryDisplay] =
          (counts[expense.categoryDisplay] ?? 0) + 1;
    }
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
}
