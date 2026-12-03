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
String buildExpenseCsv(Iterable<ExpenseItem> expenses) {
  final rows = <List<String>>[
    kExpenseCsvHeader,
    for (final expense in expenses) _rowFor(expense),
  ];
  return rows.map((row) => row.map(_escape).join(',')).join('\r\n');
}

List<String> _rowFor(ExpenseItem expense) {
  final date = expense.expenseDate ?? expense.createdAt;
  return [
    _isoDate(date),
    expense.merchant?.trim() ?? '',
    expense.amount == null ? '' : expense.amount!.toStringAsFixed(2),
    expense.category?.trim() ?? '',
    expense.description?.replaceAll(RegExp(r'\s+'), ' ').trim() ?? '',
    expense.screenshotId.toString(),
  ];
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

/// Builds a CSV document containing only expenses dated in [month].
///
/// Uses the same `expenseDate ?? createdAt` fallback as the row builder, so a
/// monthly export always matches what the dashboard shows for that month.
String buildExpenseCsvForMonth(Iterable<ExpenseItem> expenses, DateTime month) {
  final filtered = expenses.where((expense) {
    final date = expense.expenseDate ?? expense.createdAt;
    return date.year == month.year && date.month == month.month;
  });
  return buildExpenseCsv(filtered);
}

/// Total amount across [expenses], rounded once after summing.
///
/// Exposed so the export summary and the dashboard agree on the figure
/// instead of each re-implementing the fold.
double expenseCsvTotal(Iterable<ExpenseItem> expenses) {
  var total = 0.0;
  for (final expense in expenses) {
    total += expense.amount ?? 0;
  }
  return total.roundTo(2);
}

/// Number of rows [buildExpenseCsv] would emit, excluding the header.
int expenseCsvRowCount(Iterable<ExpenseItem> expenses) => expenses.length;

/// True when there is at least one expense worth exporting.
bool hasExportableExpenses(Iterable<ExpenseItem> expenses) =>
    expenses.isNotEmpty;
