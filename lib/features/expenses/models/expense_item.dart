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
    if (amount == null) return 'N/A';
    return _rupeeFormat.format(amount);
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
  bool get hasAmount => amount != null && amount! > 0;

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
}
