import '../../../core/utils/double_extensions.dart';
import '../../../core/utils/num_extensions.dart';
import '../models/expense_item.dart';

/// Header row of the exported expense spreadsheet.
const List<String> kExpenseCsvHeader = [
  'Date',
  'Merchant',
  'Amount',
  'Category',
  'Description',
  'Screenshot ID',
];

/// Builds an RFC-4180-style CSV document from [expenses].
///
/// The export is deliberately plain text (no plugin/format dependency), so it
/// opens in Sheets/Excel/Numbers and stays testable. Amounts are written with
/// a dot decimal and no currency symbol; dates use the locale-independent
/// `yyyy-MM-dd` form the expense models already store.
/// UTF-8 byte-order mark understood by Excel and Numbers.
const String expenseCsvBom = '\uFEFF';

/// [buildExpenseCsv] prefixed with [expenseCsvBom].
///
/// Without the BOM Excel guesses the system encoding and renders the ₹
/// currency symbol and non-ASCII merchant names as mojibake. Kept separate
/// from [buildExpenseCsv] so the pure row-building contract (and its tests)
/// stays unchanged.
String buildExpenseCsvDocument(Iterable<ExpenseItem> expenses) =>
    '$expenseCsvBom${buildExpenseCsv(expenses)}';

String buildExpenseCsv(Iterable<ExpenseItem> expenses) {
  final rows = <List<String>>[
    kExpenseCsvHeader,
    for (final expense in expenses) _rowFor(expense),
  ];
  return rows.map((row) => row.map(_escape).join(',')).join('\r\n');
}

List<String> _rowFor(ExpenseItem expense) {
  final date = expense.expenseDate ?? expense.createdAt;
  final amount = expense.amount;
  return [
    _isoDate(date),
    _formulaSafe(expense.merchant ?? ''),
    // Non-finite values would serialize as `NaN`/`Infinity` and break every
    // spreadsheet that imports the column; write an empty cell instead.
    amount == null || !amount.isFinite ? '' : amount.toStringAsFixed(2),
    _formulaSafe(expense.category ?? ''),
    _formulaSafe(expense.description?.replaceAll(RegExp(r'\s+'), ' ') ?? ''),
    expense.screenshotId.toString(),
  ];
}

/// Neutralizes spreadsheet formula injection from OCR-controlled text.
///
/// A merchant extracted as `=HYPERLINK(...)` or `+cmd|...` executes when the
/// CSV is opened in Excel/Sheets; prefixing an apostrophe keeps the cell as
/// literal text. Numeric amount cells are deliberately not passed through.
String _formulaSafe(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return trimmed;
  final firstNonWhitespace = value.trimLeft();
  final startsWithFormula =
      firstNonWhitespace.isNotEmpty && '=+-@'.contains(firstNonWhitespace[0]);
  return startsWithFormula ? "'$trimmed" : trimmed;
}

String _isoDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

/// Quotes a field only when it contains a delimiter, quote or newline, and
/// doubles embedded quotes — the minimum RFC-4180 escaping.
String _escape(String value) {
  if (value.contains(',') ||
      value.contains('"') ||
      value.contains('\n') ||
      value.contains('\r')) {
    return '"${value.replaceAll('"', '""')}"';
  }
  return value;
}

/// Default file name for an export made on [now] (`expenses-2026-11-30.csv`).
String expenseCsvFileName(DateTime now) => 'expenses-${_isoDate(now)}.csv';

/// File name for an export restricted to a single month
/// (`expenses-2026-11.csv`), so monthly exports do not overwrite each other.
String expenseCsvMonthFileName(DateTime month) =>
    'expenses-${month.year}-${month.month.toString().padLeft(2, '0')}.csv';

/// File name for an export of the current search results
/// (`expenses-gpay-2026-12-13.csv`).
///
/// The query is slugged to letters/digits so a search for `=HYPERLINK(...)`
/// cannot inject path separators or formula characters into the file name.
/// Long queries are truncated; an empty query falls back to the daily name.
String _fileSlug(String value, {int maxLength = 40}) {
  final slug = value
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  if (slug.length <= maxLength) return slug;
  return slug.substring(0, maxLength).replaceAll(RegExp(r'-+$'), '');
}

String expenseCsvSearchFileName(DateTime now, String query) {
  final slug = _fileSlug(query);
  if (slug.isEmpty) return expenseCsvFileName(now);
  return 'expenses-$slug-${_isoDate(now)}.csv';
}

/// Builds a CSV document containing only expenses dated in [month].
///

/// Total amount across [expenses], rounded once after summing.
///
/// Exposed so the export summary and the dashboard agree on the figure
/// instead of each re-implementing the fold.
double expenseCsvTotal(Iterable<ExpenseItem> expenses) {
  var total = 0.0;
  for (final expense in expenses) {
    final amount = expense.amount;
    // One NaN/Infinity would make the confirmation total and summary row
    // non-finite, which no currency formatter can render.
    if (amount != null && amount.isFinite) total += amount;
  }
  // A sum that overflowed to Infinity cannot be formatted or round-tripped.
  return total.isFinite ? total.roundTo(2) : 0;
}

/// Number of rows [buildExpenseCsv] would emit, excluding the header.
int expenseCsvRowCount(Iterable<ExpenseItem> expenses) => expenses.length;

/// A descriptive file name for a filtered export:
/// `expenses-food-2026-11.csv` with both filters, `expenses-2026-11.csv`
/// with only a month, `expenses-food.csv` with only a category.
String expenseCsvFilteredFileName({DateTime? month, String? category}) {
  final slug = _fileSlug(category ?? '');
  final monthPart = month == null
      ? null
      : '${month.year}-${month.month.toString().padLeft(2, '0')}';
  final parts = <String>['expenses', if (slug.isNotEmpty) slug, ?monthPart];
  return '${parts.join('-')}.csv';
}

/// A one-line confirmation for the export snackbar: `Exported 12 expenses
/// (₹4,320.00)`.
String expenseCsvConfirmation(Iterable<ExpenseItem> expenses) {
  final count = expenseCsvRowCount(expenses);
  final noun = count == 1 ? 'expense' : 'expenses';
  return 'Exported $count $noun (${expenseCsvTotal(expenses).toIndianRupees()})';
}

