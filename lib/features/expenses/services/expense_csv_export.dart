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
    _formulaSafe(expense.merchant?.trim() ?? ''),
    // Non-finite values would serialize as `NaN`/`Infinity` and break every
    // spreadsheet that imports the column; write an empty cell instead.
    amount == null || !amount.isFinite ? '' : amount.toStringAsFixed(2),
    _formulaSafe(expense.category?.trim() ?? ''),
    _formulaSafe(
      expense.description?.replaceAll(RegExp(r'\s+'), ' ').trim() ?? '',
    ),
    expense.screenshotId.toString(),
  ];
}

/// Neutralizes spreadsheet formula injection from OCR-controlled text.
///
/// A merchant extracted as `=HYPERLINK(...)` or `+cmd|...` executes when the
/// CSV is opened in Excel/Sheets; prefixing an apostrophe keeps the cell as
/// literal text. Numeric amount cells are deliberately not passed through.
String _formulaSafe(String value) {
  if (value.isEmpty) return value;
  return RegExp(r'^[=+\-@\t\r]').hasMatch(value) ? "'$value" : value;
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
String expenseCsvSearchFileName(DateTime now, String query) {
  final slug = query
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  if (slug.isEmpty) return expenseCsvFileName(now);
  final safe = slug.length > 40 ? slug.substring(0, 40) : slug;
  return 'expenses-$safe-${_isoDate(now)}.csv';
}

/// True when [expense] falls inside [month] (same `expenseDate ?? createdAt`
/// fallback the row builder uses). Shared by the monthly export and the
/// combined month+category filter so the two can never disagree about which
/// rows a month window contains.
bool _isInMonth(ExpenseItem expense, DateTime month) {
  final date = expense.expenseDate ?? expense.createdAt;
  return date.year == month.year && date.month == month.month;
}

/// Builds a CSV document containing only expenses dated in [month].
///
/// Uses the same `expenseDate ?? createdAt` fallback as the row builder, so a
/// monthly export always matches what the dashboard shows for that month.
String buildExpenseCsvForMonth(Iterable<ExpenseItem> expenses, DateTime month) {
  final filtered = expenses.where((expense) => _isInMonth(expense, month));
  return buildExpenseCsv(filtered);
}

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

/// True when there is at least one expense worth exporting.
bool hasExportableExpenses(Iterable<ExpenseItem> expenses) =>
    expenses.isNotEmpty;

/// A filtered export request for the dashboard's "Export" action.
///
/// Combines an optional [month] window with an optional [category] so a user
/// can export "Food in October" without pre-filtering the list themselves.
/// Both filters compose; a null filter means "everything".
String buildExpenseCsvFiltered(
  Iterable<ExpenseItem> expenses, {
  DateTime? month,
  String? category,
}) {
  final wantedCategory = category?.trim().toLowerCase();
  final filtered = expenses.where((expense) {
    if (month != null && !_isInMonth(expense, month)) return false;
    if (wantedCategory != null && wantedCategory.isNotEmpty) {
      final stored = (expense.category ?? '').trim().toLowerCase();
      if (stored != wantedCategory) return false;
    }
    return true;
  });
  return buildExpenseCsv(filtered);
}

/// A descriptive file name matching [buildExpenseCsvFiltered]:
/// `expenses-food-2026-11.csv` with both filters, `expenses-2026-11.csv`
/// with only a month, `expenses-food.csv` with only a category.
String expenseCsvFilteredFileName({DateTime? month, String? category}) {
  final slug = (category ?? '')
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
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

/// A CSV cell-safe summary row appended by the export preview, separated by a
/// blank line so spreadsheet readers keep it out of the data table.
String buildExpenseCsvSummary(Iterable<ExpenseItem> expenses) {
  final count = expenseCsvRowCount(expenses);
  final total = expenseCsvTotal(expenses);
  return '\r\n\r\nSummary,${_escapeText('$count rows')},'
      '${_escapeText(total.toStringAsFixed(2))}';
}

String _escapeText(String value) => value.contains(',') || value.contains('"')
    ? '"${value.replaceAll('"', '""')}"'
    : value;
