import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/shared/models/expense_model.dart';

ExpenseModel _row({
  double? amount,
  String? merchant,
  String? description,
  String? category,
  DateTime? date,
  DateTime? createdAt,
  int id = 0,
}) {
  final row = ExpenseModel()
    ..id = id
    ..screenshotId = 1
    ..amount = amount
    ..merchant = merchant
    ..description = description
    ..category = category
    ..expenseDate = date
    ..createdAt = createdAt ?? DateTime(2025, 1, 1);
  return row;
}

/// Tests for [ExpenseModel]: non-finite-safe amount helpers, fallback
/// merchant/category displays, calendar date predicates and total/month
/// filtering.
void main() {
  test('amount helpers ignore missing and non-finite values', () {
    expect(_row(amount: 10).hasAmount, isTrue);
    expect(_row(amount: 10).safeAmount, 10);
    expect(_row(amount: 0).hasAmount, isFalse);
    expect(_row(amount: -5).hasAmount, isFalse);
    expect(_row(amount: double.nan).hasAmount, isFalse);
    expect(_row(amount: double.infinity).safeAmount, 0);
    expect(_row().safeAmount, 0);
  });

  test('display merchant falls back through description to a label', () {
    expect(_row(merchant: '  Cafe ').displayMerchant, 'Cafe');
    expect(_row(merchant: '   ', description: 'Lunch').displayMerchant, 'Lunch');
    expect(_row().displayMerchant, 'Unknown merchant');
  });

  test('display category trims and defaults to Other', () {
    expect(_row(category: ' Food ').displayCategory, 'Food');
    expect(_row(category: '  ').displayCategory, 'Other');
    expect(_row().displayCategory, 'Other');
  });

  test('date predicates compare calendar fields only', () {
    final row = _row(date: DateTime(2025, 3, 15, 18, 30));
    expect(row.isInMonthOf(DateTime(2025, 3, 1)), isTrue);
    expect(row.isInMonthOf(DateTime(2025, 4, 1)), isFalse);
    expect(row.isOnSameDayAs(DateTime(2025, 3, 15, 1)), isTrue);
    expect(row.isOnSameDayAs(DateTime(2025, 3, 16)), isFalse);
    expect(_row().isInMonthOf(DateTime(2025, 3, 1)), isFalse);
    expect(_row().isOnSameDayAs(DateTime(2025, 3, 15)), isFalse);
  });

  test('amount total and month filtering stay deterministic', () {
    final rows = [
      _row(amount: 10, date: DateTime(2025, 3, 2), id: 1),
      _row(amount: 5.5, date: DateTime(2025, 3, 9), id: 2),
      _row(amount: double.nan, date: DateTime(2025, 3, 9), id: 3),
      _row(amount: 7, date: DateTime(2025, 4, 1), id: 4),
      _row(amount: 100, createdAt: DateTime(2025, 3, 20), id: 5),
    ];
    expect(rows.amountTotal, 122.5);

    final march = rows.inMonth(DateTime(2025, 3, 1));
    expect(march.map((row) => row.id), [5, 3, 2, 1]);
    expect(rows.inMonth(DateTime(2024, 1, 1)), isEmpty);
  });
}
