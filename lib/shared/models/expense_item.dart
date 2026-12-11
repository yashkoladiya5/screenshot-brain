import 'package:intl/intl.dart';

import '../../core/utils/date_extensions.dart';
import 'expense_model.dart';

/// Locale the app renders money in: Indian (lakh/crore) digit grouping with a
/// ₹ symbol, e.g. `₹1,29,900.00`.
const String kExpenseCurrencyLocale = 'en_IN';

/// Symbol prepended to every money figure in the expense UI.
const String kExpenseCurrencySymbol = '₹';

/// `₹1,29,900.00` — the `en_IN` currency pattern (`¤#,##,##0.00`) carries the
/// secondary grouping size, so lakh/crore separators come from intl rather
/// than from a hand-splitting regex.
final NumberFormat _rupeeFormat = NumberFormat.currency(
  locale: kExpenseCurrencyLocale,
  symbol: kExpenseCurrencySymbol,
  decimalDigits: 2,
);

/// Whole-rupee totals for dashboard tiles: `₹7,250`.
final NumberFormat _rupeeWholeFormat = NumberFormat.currency(
  locale: kExpenseCurrencyLocale,
  symbol: kExpenseCurrencySymbol,
  decimalDigits: 0,
);

/// Short form for tight spaces: `₹1.5L`.
final NumberFormat _rupeeCompactFormat = NumberFormat.compactCurrency(
  locale: kExpenseCurrencyLocale,
  symbol: kExpenseCurrencySymbol,
  decimalDigits: 1,
);

/// How completely the expense was parsed out of the screenshot text.
enum ExpenseStatus {
  /// Nothing usable was extracted (no amount and no merchant).
  unparsed,

  /// An amount was found but the merchant is unknown.
  amountOnly,

  /// Merchant was found but no amount could be parsed.
  merchantOnly,

  /// Amount and merchant both present — safe to show as a real expense.
  complete;

  /// Human label for chips / list subtitles.
  String get label {
    switch (this) {
      case ExpenseStatus.unparsed:
        return 'Unparsed';
      case ExpenseStatus.amountOnly:
        return 'Amount only';
      case ExpenseStatus.merchantOnly:
        return 'Merchant only';
      case ExpenseStatus.complete:
        return 'Complete';
    }
  }

  /// False when the row carries no usable spend data.
  bool get hasUsableData => this != ExpenseStatus.unparsed;
}

/// Immutable, UI-facing view model for an extracted expense.
///
/// Built from a persisted [ExpenseModel] via [ExpenseItem.fromModel]; money
/// goes through the shared intl `en_IN`/₹ formats declared above and dates
/// through [DateTimeExtensions], so the dashboard and the list rows can never
/// disagree about grouping or precision.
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

  /// Projects a persisted [ExpenseModel] onto the view model, tolerating the
  /// model's `late` fields when the extractor never filled them in.
  factory ExpenseItem.fromModel(ExpenseModel model) {
    return ExpenseItem(
      id: model.id,
      screenshotId: _safe(() => model.screenshotId) ?? 0,
      amount: model.amount,
      merchant: model.merchant,
      expenseDate: model.expenseDate,
      category: model.category,
      description: model.description,
      createdAt:
          _safe(() => model.createdAt) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  static T? _safe<T>(T Function() read) {
    try {
      return read();
    } on Error {
      return null;
    }
  }

  bool get hasAmount => amount != null;
  bool get hasMerchant => (merchant ?? '').trim().isNotEmpty;

  /// Parsing completeness derived from the raw nullable fields.
  ExpenseStatus get status {
    if (hasAmount && hasMerchant) return ExpenseStatus.complete;
    if (hasAmount) return ExpenseStatus.amountOnly;
    if (hasMerchant) return ExpenseStatus.merchantOnly;
    return ExpenseStatus.unparsed;
  }

  String get statusLabel => status.label;

  /// `₹1,29,900.00` with Indian grouping; 'N/A' when nothing was parsed.
  ///
  /// Zero renders as `₹0.00` and negatives with the locale's minus prefix
  /// (`-₹1,234.50`), never as an empty string.
  String get amountDisplay {
    final value = amount;
    if (value == null || !value.isFinite) return 'N/A';
    return _rupeeFormat.format(value);
  }

  /// Short form for tight spaces (dashboard tiles), e.g. `₹1.5L`.
  String get amountDisplayCompact {
    final value = amount;
    if (value == null || !value.isFinite) return 'N/A';
    return _rupeeCompactFormat.format(value);
  }

  /// Rupee amount rounded to whole rupees (no decimals), for totals.
  String get amountDisplayWhole {
    final value = amount;
    if (value == null || !value.isFinite) return 'N/A';
    return _rupeeWholeFormat.format(value);
  }

  /// True when both an amount and a merchant are known — the minimum for a
  /// row to be useful in the expense dashboard.
  bool get isComplete => hasAmount && hasMerchant;

  /// A one-line row subtitle: `Merchant · Category · Mar 3`, skipping any
  /// part that is missing so a blank merchant does not leave a stray dot.
  String get rowSubtitle {
    final parts = <String>[
      if (hasMerchant) merchantDisplay,
      categoryDisplay,
      dateDisplay,
    ];
    return parts.join(' · ');
  }

  /// True when the expense was recorded in the same month as [reference]
  /// (defaults to now), matching the dashboard's month buckets.
  bool isInMonthOf(DateTime reference) {
    // Use the same effective date as the dashboard's month buckets: rows
    // without an extracted date are grouped by creation time there, and this
    // predicate used to disagree for exactly those rows.
    final date = expenseDate ?? createdAt;
    return date.year == reference.year && date.month == reference.month;
  }

  /// Merchant name or a placeholder when the extractor could not find one.
  String get merchantDisplay =>
      hasMerchant ? merchant!.trim() : 'Unknown merchant';

  /// True when the expense has a description or a merchant worth searching
  /// by — the row is "findable" in the expense search.
  bool get isSearchable => hasMerchant || (description ?? '').trim().isNotEmpty;

  /// True when the extracted amount is suspiciously high for a single
  /// receipt (over ten lakh), which almost always means OCR merged a
  /// balance with a payment. The dashboard flags these for review.
  bool get hasSuspiciousAmount {
    final value = amount;
    return value != null && value.isFinite && value > 1000000;
  }

  /// Whitespace-only values fall back to the placeholder and padded values
  /// are trimmed, matching how `AnalyticsService` buckets categories —
  /// otherwise the same row shows a blank chip here but 'Uncategorized' on
  /// the dashboard.
  String get categoryDisplay {
    final trimmed = (category ?? '').trim();
    return trimmed.isEmpty ? 'Uncategorized' : trimmed;
  }

  /// Free-text note, or an empty string when absent (never null, so callers
  /// can render it without a null check).
  String get descriptionDisplay {
    final text = (description ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.length <= 100) return text;
    // Back off one code unit when the cut lands on the high half of a
    // surrogate pair: receipt notes are full of emoji ("🍕 paid via UPI"), and
    // slicing mid-pair leaves a lone dangling surrogate that renders as '?'.
    var cut = 100;
    if ((text.codeUnitAt(cut - 1) & 0xFC00) == 0xD800) cut -= 1;
    return '${text.substring(0, cut)}…';
  }

  /// '24 Oct 2023' for the purchase date; 'N/A' when the date was not parsed.
  String get dateDisplay {
    final date = expenseDate;
    if (date == null) return 'N/A';
    return date.formatted;
  }

  /// 'Oct 24, 2023' variant used in titles and accessibility labels.
  String get standardDateDisplay {
    final date = expenseDate;
    if (date == null) return 'N/A';
    return date.toStandardFormat();
  }

  /// Month header label ('Oct 2023'); empty when there is no purchase date.
  String get monthLabel {
    final date = expenseDate;
    if (date == null) return '';
    return date.monthYear;
  }

  /// When the row was extracted, relative to now ('Today at 4:30 PM').
  String get createdDisplay => createdAt.toRelativeString();

  /// [createdDisplay] pinned to [reference] for deterministic rendering.
  String createdDisplayAgainst(DateTime reference) =>
      createdAt.toRelativeString(reference: reference);

  ExpenseItem copyWith({
    int? id,
    int? screenshotId,
    double? amount,
    String? merchant,
    DateTime? expenseDate,
    String? category,
    String? description,
    DateTime? createdAt,
    bool clearAmount = false,
    bool clearMerchant = false,
    bool clearExpenseDate = false,
    bool clearCategory = false,
    bool clearDescription = false,
  }) {
    return ExpenseItem(
      id: id ?? this.id,
      screenshotId: screenshotId ?? this.screenshotId,
      amount: clearAmount ? null : (amount ?? this.amount),
      merchant: clearMerchant ? null : (merchant ?? this.merchant),
      expenseDate: clearExpenseDate ? null : (expenseDate ?? this.expenseDate),
      category: clearCategory ? null : (category ?? this.category),
      description: clearDescription ? null : (description ?? this.description),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ExpenseItem &&
        other.id == id &&
        other.screenshotId == screenshotId &&
        other.amount == amount &&
        other.merchant == merchant &&
        other.expenseDate == expenseDate &&
        other.category == category &&
        other.description == description &&
        other.createdAt == createdAt;
  }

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

  @override
  String toString() =>
      'ExpenseItem(id: $id, screenshotId: $screenshotId, amount: $amount, '
      'merchant: $merchant, expenseDate: $expenseDate, status: ${status.name})';
}

/// Aggregation helpers over a list of expenses, shared by the dashboard and
/// the CSV export.
extension ExpenseItemCollection on Iterable<ExpenseItem> {
  /// Total amount across the collection, ignoring rows without an amount.
  double get amountTotal {
    var total = 0.0;
    for (final expense in this) {
      final value = expense.amount;
      // One NaN/Infinity from OCR used to poison every total that folds this
      // collection, including the dashboard tiles and CSV export.
      if (value != null && value.isFinite) total += value;
    }
    return total;
  }

  /// The collection split into `(incomplete, complete)` rows, so the
  /// dashboard can surface expenses missing an amount or merchant.
  (List<ExpenseItem>, List<ExpenseItem>) get byReviewState => (
    [
      for (final e in this)
        if (!e.isComplete) e,
    ],
    [
      for (final e in this)
        if (e.isComplete) e,
    ],
  );

  /// The single largest expense, or null when nothing has an amount.
  ExpenseItem? get largestByAmount {
    ExpenseItem? best;
    for (final expense in this) {
      final value = expense.amount;
      if (value == null || !value.isFinite || value <= 0) continue;
      final bestValue = best?.amount;
      if (best == null || value > (bestValue ?? 0)) {
        best = expense;
      }
    }
    return best;
  }
}
