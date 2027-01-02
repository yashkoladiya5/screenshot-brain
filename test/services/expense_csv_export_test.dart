import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/features/expenses/models/expense_item.dart';
import 'package:screenshot_brain/features/expenses/services/expense_csv_export.dart';

ExpenseItem _expense({
  int id = 1,
  int screenshotId = 7,
  double? amount = 1234.5,
  String? merchant = 'Cafe',
  DateTime? date,
  String? category = 'Food',
  String? description = 'Lunch',
}) {
  return ExpenseItem(
    id: id,
    screenshotId: screenshotId,
    amount: amount,
    merchant: merchant,
    expenseDate: date,
    category: category,
    description: description,
    createdAt: DateTime(2026, 11, 30, 12),
  );
}

/// Tests for expense CSV export: headers, normalized rows and date
/// fallbacks, quoting/escaping, BOM, file naming and formula-injection/CSV
/// safety.
void main() {
  group('buildExpenseCsv', () {
    test('writes the header even with no expenses', () {
      expect(
        buildExpenseCsv(const []),
        'Date,Merchant,Amount,Category,'
        'Description,Screenshot ID',
      );
    });

    test('writes one normalized row per expense', () {
      final csv = buildExpenseCsv([
        _expense(
          date: DateTime(2026, 1, 5),
          description: '  Lunch\n with tea ',
        ),
      ]);
      final lines = csv.split('\r\n');
      expect(lines, hasLength(2));
      expect(lines[1], '2026-01-05,Cafe,1234.50,Food,Lunch with tea,7');
    });

    test('falls back to createdAt when the receipt date was not parsed', () {
      final csv = buildExpenseCsv([_expense(date: null, amount: null)]);
      expect(csv, contains('2026-11-30,Cafe,,Food,Lunch,7'));
    });

    test('quotes commas, quotes and newlines and doubles embedded quotes', () {
      final csv = buildExpenseCsv([
        _expense(
          merchant: 'Smith, "Bob" & Co',
          category: 'Food\nDrink',
          description: 'Note, with "quotes"',
        ),
      ]);
      final row = csv.split('\r\n').last;
      expect(row, contains('"Smith, ""Bob"" & Co"'));
      expect(row, contains('"Food\nDrink"'));
      expect(row, contains('"Note, with ""quotes"""'));
    });

    test('file name is stable and date-stamped', () {
      expect(
        expenseCsvFileName(DateTime(2026, 3, 9)),
        'expenses-2026-03-09.csv',
      );
    });

    test('file documents start with a UTF-8 BOM for Excel', () {
      final document = buildExpenseCsvDocument(const []);
      expect(document.startsWith(expenseCsvBom), isTrue);
      expect(document.substring(1), buildExpenseCsv(const []));
    });

    test('search exports slug the query and keep the daily suffix', () {
      final now = DateTime(2026, 3, 9);
      expect(
        expenseCsvSearchFileName(now, 'GPAY'),
        'expenses-gpay-2026-03-09.csv',
      );
      expect(
        expenseCsvSearchFileName(now, '  Train   Ticket '),
        'expenses-train-ticket-2026-03-09.csv',
      );
      expect(
        expenseCsvSearchFileName(now, '../=evil'),
        'expenses-evil-2026-03-09.csv',
      );
      expect(expenseCsvSearchFileName(now, '   '), 'expenses-2026-03-09.csv');
    });

    test('long search queries are truncated in the file name', () {
      final name = expenseCsvSearchFileName(DateTime(2026, 3, 9), 'a' * 80);
      expect(name, 'expenses-${'a' * 40}-2026-03-09.csv');
    });

    test('truncating a search slug does not leave a trailing separator', () {
      final name = expenseCsvSearchFileName(
        DateTime(2026, 3, 9),
        '${'a' * 39} b',
      );
      expect(name, 'expenses-${'a' * 39}-2026-03-09.csv');
    });

    test('filtered category slugs are capped without trailing separators', () {
      final now = DateTime(2026, 3, 9);
      expect(
        expenseCsvFilteredFileName(
          month: now,
          category: '${'a' * 39} b',
        ),
        'expenses-${'a' * 39}-2026-03.csv',
      );
      expect(
        expenseCsvFilteredFileName(category: 'b' * 60),
        'expenses-${'b' * 40}.csv',
      );
    });
  });
  group('CSV safety', () {
    test('non-finite amounts serialize as an empty cell', () {
      final csv = buildExpenseCsv([
        _expense(amount: double.nan),
        _expense(id: 2, amount: double.infinity),
      ]);
      final lines = csv.split('\r\n');
      expect(lines[1].split(',')[2], '');
      expect(lines[2].split(',')[2], '');
    });

    test('formula-looking merchant and description text is neutralized', () {
      final csv = buildExpenseCsv([
        _expense(
          merchant: '=HYPERLINK("http://evil")',
          description: '+cmd|calc',
        ),
      ]);
      expect(csv, contains("'=HYPERLINK"));
      expect(csv, contains('""http://evil""'));
      expect(csv, contains("'+cmd|calc"));
    });

    test('formula markers after leading whitespace are neutralized', () {
      final csv = buildExpenseCsv([
        _expense(
          merchant: '   =1+1',
          category: '\t@SUM(1,1)',
          description: ' +cmd|calc',
        ),
      ]);

      expect(csv, contains("'=1+1"));
      expect(csv, contains("\"'@SUM(1,1)\""));
      expect(csv, contains("'+cmd|calc"));
    });

    test('total ignores non-finite amounts', () {
      expect(
        expenseCsvTotal([
          _expense(amount: 10),
          _expense(id: 2, amount: double.infinity),
        ]),
        10,
      );
    });
  });
}
