import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/features/expenses/models/expense_item.dart';

ExpenseItem _item() => ExpenseItem(
  id: 1,
  screenshotId: 7,
  amount: 250,
  merchant: 'Big Basket',
  expenseDate: DateTime.utc(2025, 6, 18),
  category: 'Food',
  description: 'Groceries',
  createdAt: DateTime.utc(2025, 6, 18, 9),
);

/// Tests for [ExpenseItem.copyWith]: null arguments preserve existing values
/// and explicit flags clear nullable fields.
void main() {
  group('ExpenseItem.copyWith', () {
    test('null arguments keep the existing values', () {
      final copy = _item().copyWith();
      expect(copy.amount, 250);
      expect(copy.merchant, 'Big Basket');
      expect(copy.expenseDate, DateTime.utc(2025, 6, 18));
      expect(copy.category, 'Food');
      expect(copy.description, 'Groceries');
    });

    test('clear flags remove nullable fields', () {
      final copy = _item().copyWith(
        clearAmount: true,
        clearMerchant: true,
        clearExpenseDate: true,
        clearCategory: true,
        clearDescription: true,
      );
      expect(copy.amount, isNull);
      expect(copy.merchant, isNull);
      expect(copy.expenseDate, isNull);
      expect(copy.category, isNull);
      expect(copy.description, isNull);
      expect(copy.id, 1);
      expect(copy.screenshotId, 7);
      expect(copy.createdAt, DateTime.utc(2025, 6, 18, 9));
    });
  });
}
