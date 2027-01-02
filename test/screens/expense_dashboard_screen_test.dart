import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:screenshot_brain/core/theme/app_theme.dart';
import 'package:screenshot_brain/core/widgets/error_widget.dart';
import 'package:screenshot_brain/core/widgets/loading_widget.dart';
import 'package:screenshot_brain/features/expenses/models/expense_item.dart';
import 'package:screenshot_brain/features/expenses/providers/expense_mutations.dart';
import 'package:screenshot_brain/features/expenses/providers/expense_provider.dart';
import 'package:screenshot_brain/features/expenses/screens/expense_dashboard_screen.dart';
import 'package:screenshot_brain/features/screenshots/providers/screenshot_provider.dart';

Widget _wrap(List<Override> overrides) => ProviderScope(
  overrides: overrides,
  child: MaterialApp(
    theme: ScreenshotBrainTheme.light,
    home: const ExpenseDashboardScreen(),
  ),
);

ExpenseItem _expense({
  required int id,
  required double amount,
  required String merchant,
  String category = 'Food',
  DateTime? expenseDate,
}) {
  final now = DateTime.now();
  return ExpenseItem(
    id: id,
    screenshotId: id,
    amount: amount,
    merchant: merchant,
    expenseDate: expenseDate ?? now,
    category: category,
    description: '$merchant receipt',
    createdAt: now,
  );
}

class _RecordingScanNotifier extends ScanScreenshotsNotifier {
  int scanCalls = 0;

  @override
  Future<void> scan() async => scanCalls++;
}

/// Widget tests for [ExpenseDashboardScreen]: loading and error states,
/// totals/insights/filters, empty states, detail sheet copying, sorting,
/// summary cards and ranking filters.
void main() {
  group('ExpenseDashboardScreen', () {
    testWidgets('shows the shared loading widget while the snapshot runs', (
      tester,
    ) async {
      final gate = Completer<List<ExpenseItem>>();
      await tester.pumpWidget(
        _wrap([expenseListProvider.overrideWith((ref) => gate.future)]),
      );

      expect(find.byType(LoadingWidget), findsOneWidget);
      expect(find.text('Loading expenses...'), findsOneWidget);

      gate.complete(const []);
      await tester.pumpAndSettle();
      expect(find.byType(LoadingWidget), findsNothing);
    });

    testWidgets('surfaces repository failures with a working retry', (
      tester,
    ) async {
      var attempts = 0;
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith((ref) async {
            attempts++;
            throw StateError('isar unavailable');
          }),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AppErrorWidget), findsOneWidget);
      expect(
        find.text("We couldn't load your expenses. Please try again."),
        findsOneWidget,
      );
      expect(find.textContaining('isar unavailable'), findsNothing);

      await tester.tap(find.byKey(const Key('appErrorRetryButton')));
      await tester.pumpAndSettle();
      expect(attempts, greaterThan(1));
    });

    testWidgets('renders totals, insights and filters by merchant', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(id: 1, amount: 500, merchant: 'Cafe Nero'),
              _expense(
                id: 2,
                amount: 250,
                merchant: 'Uber',
                category: 'Travel',
              ),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.text('Spending Trend'), findsOneWidget);
      expect(find.text('Top Merchants'), findsOneWidget);
      expect(find.text('Cafe Nero'), findsWidgets);
      expect(find.text('Uber'), findsWidgets);

      await tester.enterText(find.byType(TextField), 'cafe');
      await tester.pumpAndSettle();

      expect(find.text('Search Results'), findsOneWidget);
      expect(find.text('Cafe Nero'), findsWidgets);
    });

    testWidgets('empty search result offers a clear action', (tester) async {
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [_expense(id: 1, amount: 500, merchant: 'Cafe')],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'zzzz');
      await tester.pumpAndSettle();

      expect(find.text('No Expenses Found'), findsOneWidget);
      expect(find.text('Clear Search'), findsOneWidget);

      await tester.ensureVisible(find.text('Clear Search'));
      await tester.tap(find.text('Clear Search'));
      await tester.pumpAndSettle();

      expect(find.text('No Expenses Found'), findsNothing);
      expect(find.textContaining('Recent Expenses'), findsOneWidget);
    });

    testWidgets('empty library offers a scan action', (tester) async {
      final scanner = _RecordingScanNotifier();
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith((ref) async => const []),
          scanScreenshotsProvider.overrideWith(() => scanner),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.text('No expenses recorded yet'), findsOneWidget);
      expect(find.text('No Expenses Yet'), findsOneWidget);

      await tester.ensureVisible(find.text('Scan Now').first);
      await tester.tap(find.text('Scan Now').first);
      await tester.pump();
      expect(scanner.scanCalls, 1);
    });

    testWidgets('tapping an expense opens its detail sheet', (tester) async {
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(id: 1, amount: 500, merchant: 'Cafe Nero'),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      final card = find.byKey(const ValueKey('expenseCard_1'));
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pumpAndSettle();

      expect(find.text('Expense'), findsOneWidget);
      expect(find.text('Cafe Nero receipt'), findsOneWidget);
      expect(find.byKey(const Key('viewExpenseScreenshot')), findsOneWidget);
    });

    testWidgets('the expense sheet copies its details', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(id: 1, amount: 500, merchant: 'Cafe Nero'),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      final card = find.byKey(const ValueKey('expenseCard_1'));
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('copyExpenseDetails')));
      await tester.pumpAndSettle();

      expect(copied, contains('Cafe Nero'));
      expect(copied, contains('500'));
      expect(find.text('Expense details copied.'), findsOneWidget);
    });

    testWidgets('recent expenses can be sorted by amount', (tester) async {
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(id: 1, amount: 500, merchant: 'Cafe'),
              _expense(id: 2, amount: 900, merchant: 'Uber'),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      final sort = find.byKey(const Key('expenseRecentSort'));
      await tester.ensureVisible(sort);
      await tester.tap(sort);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Highest amount'));
      await tester.pumpAndSettle();

      final uber = tester.getTopLeft(
        find.byKey(const ValueKey('expenseCard_2')),
      );
      final cafe = tester.getTopLeft(
        find.byKey(const ValueKey('expenseCard_1')),
      );
      expect(uber.dy, lessThan(cafe.dy));
    });

    testWidgets('search results can be sorted by amount', (tester) async {
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(id: 1, amount: 500, merchant: 'Cafe Nero'),
              _expense(id: 2, amount: 900, merchant: 'Cafe Mocha'),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'cafe');
      await tester.pumpAndSettle();

      final sort = find.byKey(const Key('expenseSearchSort'));
      await tester.ensureVisible(sort);
      await tester.tap(sort);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Highest amount'));
      await tester.pumpAndSettle();

      final higher = tester.getTopLeft(
        find.byKey(const ValueKey('expenseCard_2')),
      );
      final lower = tester.getTopLeft(
        find.byKey(const ValueKey('expenseCard_1')),
      );
      expect(higher.dy, lessThan(lower.dy));
    });

    testWidgets('summary shows the average expense', (tester) async {
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(id: 1, amount: 500, merchant: 'Cafe'),
              _expense(id: 2, amount: 250, merchant: 'Uber'),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.text('Avg ₹375.00'), findsOneWidget);
    });

    testWidgets('summary names the largest expense', (tester) async {
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(id: 1, amount: 500, merchant: 'Cafe'),
              _expense(id: 2, amount: 900, merchant: 'Uber'),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Largest Uber'), findsOneWidget);
    });

    testWidgets('summary compares this month with last month', (tester) async {
      final now = DateTime.now();
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(id: 1, amount: 500, merchant: 'Cafe'),
              _expense(
                id: 2,
                amount: 400,
                merchant: 'Uber',
                expenseDate: DateTime(now.year, now.month - 1, 15),
              ),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.text('+25% vs last month'), findsOneWidget);
    });

    testWidgets('weekday card bars follow the daily totals', (tester) async {
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(
                id: 1,
                amount: 500,
                merchant: 'Cafe',
                expenseDate: DateTime(2026, 1, 5),
              ),
              _expense(
                id: 2,
                amount: 100,
                merchant: 'Uber',
                expenseDate: DateTime(2026, 1, 6),
              ),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.text('Spending by Weekday'), findsOneWidget);
      expect(find.byKey(const Key('weekdayBar_1')), findsOneWidget);
      expect(find.byKey(const Key('weekdayBar_7')), findsOneWidget);
      final monday = tester.getSize(find.byKey(const Key('weekdayBar_1')));
      final tuesday = tester.getSize(find.byKey(const Key('weekdayBar_2')));
      expect(monday.height, greaterThan(tuesday.height));
    });

    testWidgets('weekday bars announce their totals', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(
                id: 1,
                amount: 500,
                merchant: 'Cafe',
                expenseDate: DateTime(2026, 1, 5),
              ),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsLabel(RegExp(r'Monday: ₹500\.00')),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('weekday overflow keeps the bar height finite', (tester) async {
      final router = GoRouter(
        initialLocation: '/expenses?category=Travel',
        routes: [
          GoRoute(
            path: '/expenses',
            builder: (_, _) => const ExpenseDashboardScreen(),
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            expenseListProvider.overrideWith(
              (ref) async => [
                _expense(
                  id: 1,
                  amount: double.maxFinite,
                  merchant: '',
                  expenseDate: DateTime(2026, 1, 5),
                ),
                _expense(
                  id: 2,
                  amount: double.maxFinite,
                  merchant: '',
                  expenseDate: DateTime(2026, 1, 12),
                ),
              ],
            ),
          ],
          child: MaterialApp.router(
            theme: ScreenshotBrainTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final monday = tester.getSize(find.byKey(const Key('weekdayBar_1')));
      expect(monday.height.isFinite, isTrue);
      expect(monday.height, greaterThanOrEqualTo(4));
    });

    testWidgets('active filters render as removable chips', (tester) async {
      final now = DateTime.now();
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(id: 1, amount: 500, merchant: 'Cafe'),
              _expense(
                id: 2,
                amount: 250,
                merchant: 'Uber',
                category: 'Travel',
                expenseDate: DateTime(now.year, now.month - 1, 15),
              ),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      final travel = find.byKey(const Key('expenseCategory_Travel'));
      await tester.ensureVisible(travel);
      await tester.tap(travel);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('expenseCategoryFilterChip')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('removeExpenseCategoryFilter')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('expenseCategoryFilterChip')), findsNothing);
      expect(find.byKey(const ValueKey('expenseCard_1')), findsOneWidget);
    });

    testWidgets('top merchants can rank by amount or by count', (tester) async {
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(id: 1, amount: 900, merchant: 'Big'),
              _expense(id: 2, amount: 50, merchant: 'Frequent'),
              _expense(id: 3, amount: 50, merchant: 'Frequent'),
              _expense(id: 4, amount: 50, merchant: 'Frequent'),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      double top(String merchant) =>
          tester.getTopLeft(find.byKey(Key('expenseMerchant_$merchant'))).dy;

      expect(top('Big'), lessThan(top('Frequent')));

      // The categories section also exposes a "By count" action; the
      // merchants one is first in the scroll view.
      final byCount = find.text('By count').first;
      await tester.ensureVisible(byCount);
      await tester.tap(byCount);
      await tester.pumpAndSettle();

      expect(top('Frequent'), lessThan(top('Big')));
    });

    testWidgets('categories can rank by count', (tester) async {
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(id: 1, amount: 900, merchant: 'Cafe'),
              _expense(id: 2, amount: 40, merchant: 'Bus', category: 'Travel'),
              _expense(
                id: 3,
                amount: 40,
                merchant: 'Metro',
                category: 'Travel',
              ),
              _expense(
                id: 4,
                amount: 40,
                merchant: 'Train',
                category: 'Travel',
              ),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      double top(String category) =>
          tester.getTopLeft(find.byKey(Key('expenseCategory_$category'))).dy;

      expect(top('Food'), lessThan(top('Travel')));

      // The merchants card also exposes a "By count" action; the category
      // one is the last in the scroll view.
      final byCount = find.text('By count').last;
      await tester.ensureVisible(byCount);
      await tester.tap(byCount);
      await tester.pumpAndSettle();

      expect(top('Travel'), lessThan(top('Food')));
    });

    testWidgets('the largest expense line searches for its merchant', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(id: 1, amount: 500, merchant: 'Cafe'),
              _expense(id: 2, amount: 900, merchant: 'Uber'),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('expenseLargestLink')));
      await tester.pumpAndSettle();

      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Uber',
      );
      expect(find.byKey(const ValueKey('expenseCard_2')), findsOneWidget);
      expect(find.byKey(const ValueKey('expenseCard_1')), findsNothing);
    });

    testWidgets('a non-finite prior-month row does not hide the delta', (
      tester,
    ) async {
      final now = DateTime.now();
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              ExpenseItem(
                id: 1,
                screenshotId: 1,
                amount: 400,
                merchant: 'Cafe',
                category: 'Food',
                expenseDate: DateTime(now.year, now.month, 5),
                createdAt: DateTime(now.year, now.month, 5),
              ),
              ExpenseItem(
                id: 2,
                screenshotId: 2,
                amount: 320,
                merchant: 'Diner',
                category: 'Food',
                expenseDate: DateTime(now.year, now.month - 1, 15),
                createdAt: DateTime(now.year, now.month - 1, 15),
              ),
              ExpenseItem(
                id: 3,
                screenshotId: 3,
                amount: double.nan,
                merchant: 'Corrupt',
                category: 'Food',
                expenseDate: DateTime(now.year, now.month - 1, 16),
                createdAt: DateTime(now.year, now.month - 1, 16),
              ),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.text('+25% vs last month'), findsOneWidget);
    });

    testWidgets('prior-month overflow hides the comparison delta', (
      tester,
    ) async {
      final now = DateTime.now();
      final router = GoRouter(
        initialLocation: '/expenses?category=Travel',
        routes: [
          GoRoute(
            path: '/expenses',
            builder: (_, _) => const ExpenseDashboardScreen(),
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            expenseListProvider.overrideWith(
              (ref) async => [
                _expense(id: 1, amount: 500, merchant: ''),
                _expense(
                  id: 2,
                  amount: double.maxFinite,
                  merchant: '',
                  expenseDate: DateTime(now.year, now.month - 1, 15),
                ),
                _expense(
                  id: 3,
                  amount: double.maxFinite,
                  merchant: '',
                  expenseDate: DateTime(now.year, now.month - 1, 16),
                ),
              ],
            ),
          ],
          child: MaterialApp.router(
            theme: ScreenshotBrainTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('expenseMonthlyDelta')), findsNothing);
      expect(find.textContaining('NaN%'), findsNothing);
    });

    testWidgets('the month delta filters the previous month', (tester) async {
      final now = DateTime.now();
      final lastMonth = DateTime(now.year, now.month - 1, 15);
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(id: 1, amount: 500, merchant: 'Cafe'),
              _expense(
                id: 2,
                amount: 400,
                merchant: 'Uber',
                expenseDate: lastMonth,
              ),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('expenseMonthlyDeltaLink')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Recent Expenses ·'), findsOneWidget);
      expect(find.byKey(const ValueKey('expenseCard_2')), findsOneWidget);
      expect(find.byKey(const ValueKey('expenseCard_1')), findsNothing);
    });

    testWidgets('category breakdown hides zero and negative buckets', (
      tester,
    ) async {
      final now = DateTime.now();
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              ExpenseItem(
                id: 1,
                screenshotId: 1,
                amount: 100,
                merchant: 'Cafe',
                category: 'Food',
                expenseDate: DateTime(now.year, now.month, 5),
                createdAt: DateTime(now.year, now.month, 5),
              ),
              ExpenseItem(
                id: 2,
                screenshotId: 2,
                amount: -40,
                merchant: 'Refund',
                category: 'Refund',
                expenseDate: DateTime(now.year, now.month, 6),
                createdAt: DateTime(now.year, now.month, 6),
              ),
              ExpenseItem(
                id: 3,
                screenshotId: 3,
                amount: 0,
                merchant: 'Zero',
                category: 'Empty',
                expenseDate: DateTime(now.year, now.month, 7),
                createdAt: DateTime(now.year, now.month, 7),
              ),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('expenseCategory_Food')),
      );
      expect(find.byKey(const Key('expenseCategory_Food')), findsOneWidget);
      expect(find.byKey(const Key('expenseCategory_Refund')), findsNothing);
      expect(find.byKey(const Key('expenseCategory_Empty')), findsNothing);
    });

    testWidgets('the recent list can expand beyond its cap', (tester) async {
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              for (var i = 1; i <= 12; i++)
                _expense(id: i, amount: 100.0 + i, merchant: 'Shop $i'),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      // Newest-first keeps ids 12..3; the oldest rows are the ones capped.
      expect(find.byKey(const ValueKey('expenseCard_2')), findsNothing);
      expect(find.text('Show all (12)'), findsOneWidget);

      final showAll = find.byKey(const Key('showAllRecentExpenses'));
      await tester.ensureVisible(showAll);
      await tester.tap(showAll);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('expenseCard_2')), findsOneWidget);
      expect(find.byKey(const Key('showAllRecentExpenses')), findsNothing);
    });

    testWidgets('tapping a top merchant runs an in-memory search', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(id: 1, amount: 500, merchant: 'Cafe Nero'),
              _expense(
                id: 2,
                amount: 250,
                merchant: 'Uber',
                category: 'Travel',
              ),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      final merchant = find.byKey(const Key('expenseMerchant_Uber'));
      await tester.ensureVisible(merchant);
      await tester.tap(merchant);
      await tester.pumpAndSettle();

      expect(find.textContaining('1 found'), findsOneWidget);
      expect(find.byKey(const ValueKey('expenseCard_2')), findsOneWidget);
      expect(find.byKey(const ValueKey('expenseCard_1')), findsNothing);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Uber',
      );
    });

    testWidgets('route search query seeds the search field', (tester) async {
      final router = GoRouter(
        initialLocation: '/expenses?search=cafe',
        routes: [
          GoRoute(
            path: '/expenses',
            builder: (_, _) => const ExpenseDashboardScreen(),
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            expenseListProvider.overrideWith(
              (ref) async => [
                _expense(id: 1, amount: 500, merchant: 'Cafe Nero'),
                _expense(id: 2, amount: 250, merchant: 'Uber'),
              ],
            ),
          ],
          child: MaterialApp.router(
            theme: ScreenshotBrainTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, 'cafe');
      expect(find.byKey(const ValueKey('expenseCard_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('expenseCard_2')), findsNothing);
    });

    testWidgets('route query preselects month and category filters', (
      tester,
    ) async {
      final now = DateTime.now();
      final lastMonth = DateTime(now.year, now.month - 1, 1);
      final monthParam =
          '${lastMonth.year}-${lastMonth.month.toString().padLeft(2, '0')}';
      final router = GoRouter(
        initialLocation: '/expenses?month=$monthParam&category=Travel',
        routes: [
          GoRoute(
            path: '/expenses',
            builder: (_, _) => const ExpenseDashboardScreen(),
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            expenseListProvider.overrideWith(
              (ref) async => [
                _expense(
                  id: 1,
                  amount: 500,
                  merchant: 'Cafe',
                  expenseDate: lastMonth,
                ),
                _expense(
                  id: 2,
                  amount: 250,
                  merchant: 'Uber',
                  category: 'Travel',
                  expenseDate: lastMonth,
                ),
                _expense(
                  id: 3,
                  amount: 100,
                  merchant: 'Metro',
                  category: 'Travel',
                  expenseDate: DateTime(now.year, now.month - 2, 15),
                ),
              ],
            ),
          ],
          child: MaterialApp.router(
            theme: ScreenshotBrainTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('expenseCard_2')), findsOneWidget);
      expect(find.byKey(const ValueKey('expenseCard_1')), findsNothing);
      expect(find.byKey(const ValueKey('expenseCard_3')), findsNothing);
      expect(find.textContaining('Recent Expenses · Travel ·'), findsOneWidget);
    });

    testWidgets('tapping the monthly total filters to this month', (
      tester,
    ) async {
      final now = DateTime.now();
      final lastMonth = DateTime(now.year, now.month - 1, 15);
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(id: 1, amount: 500, merchant: 'Cafe'),
              _expense(
                id: 2,
                amount: 250,
                merchant: 'Uber',
                expenseDate: lastMonth,
              ),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('expenseMonthlyAverage')), findsOneWidget);
      await tester.tap(find.byKey(const Key('expenseMonthlyTotal')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Recent Expenses ·'), findsOneWidget);
      expect(find.byKey(const ValueKey('expenseCard_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('expenseCard_2')), findsNothing);
    });

    testWidgets('tapping a trend bar filters by month and can be cleared', (
      tester,
    ) async {
      final now = DateTime.now();
      final lastMonth = DateTime(now.year, now.month - 1, 15);
      final twoMonthsAgo = DateTime(now.year, now.month - 2, 15);
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(
                id: 1,
                amount: 500,
                merchant: 'Cafe',
                expenseDate: lastMonth,
              ),
              _expense(
                id: 2,
                amount: 250,
                merchant: 'Uber',
                category: 'Travel',
                expenseDate: twoMonthsAgo,
              ),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      final bar = find.byKey(
        Key('expenseMonth_${lastMonth.year}_${lastMonth.month}'),
      );
      await tester.ensureVisible(bar);
      await tester.tap(bar);
      await tester.pumpAndSettle();

      expect(find.textContaining('Recent Expenses ·'), findsOneWidget);
      expect(find.byKey(const ValueKey('expenseCard_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('expenseCard_2')), findsNothing);

      final clear = find.byKey(const Key('clearExpenseFilters'));
      await tester.ensureVisible(clear);
      await tester.tap(clear);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('expenseCard_2')), findsOneWidget);
    });

    testWidgets('the category filter also narrows search results', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(id: 1, amount: 500, merchant: 'Cafe Nero'),
              _expense(
                id: 2,
                amount: 250,
                merchant: 'Uber Ride',
                category: 'Travel',
              ),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      final travel = find.byKey(const Key('expenseCategory_Travel'));
      await tester.ensureVisible(travel);
      await tester.tap(travel);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'e');
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('expenseCard_2')), findsOneWidget);
      expect(find.byKey(const ValueKey('expenseCard_1')), findsNothing);
    });

    testWidgets('search results show the matching total', (tester) async {
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(id: 1, amount: 500, merchant: 'Cafe Nero'),
              _expense(id: 2, amount: 250, merchant: 'Cafe Mocha'),
              _expense(id: 3, amount: 900, merchant: 'Uber'),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'cafe');
      await tester.pumpAndSettle();

      expect(find.text('2 found · ₹750.00'), findsOneWidget);
    });

    testWidgets('recategorizes an expense from its card', (tester) async {
      final updates = <String, String>{};
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(id: 1, amount: 500, merchant: 'Cafe', category: 'Food'),
            ],
          ),
          updateExpenseCategoryProvider.overrideWith((ref, args) async {
            updates[args.id.toString()] = args.category;
          }),
        ]),
      );
      await tester.pumpAndSettle();

      final menu = find.byKey(const Key('expenseCategoryMenu_1'));
      await tester.ensureVisible(menu);
      await tester.tap(menu);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('expenseCategoryOption_1_Travel')));
      await tester.pumpAndSettle();

      expect(updates, {'1': 'Travel'});
      expect(find.text('Moved to Travel.'), findsOneWidget);
    });

    testWidgets('category breakdown filters recent expenses', (tester) async {
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(id: 1, amount: 500, merchant: 'Cafe Nero'),
              _expense(
                id: 2,
                amount: 250,
                merchant: 'Uber',
                category: 'Travel',
              ),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      final travel = find.byKey(const Key('expenseCategory_Travel'));
      await tester.ensureVisible(travel);
      await tester.tap(travel);
      await tester.pumpAndSettle();

      expect(find.text('Recent Expenses · Travel'), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('expenseCategoryCount_Travel')))
            .data,
        '1',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const Key('expenseCategoryCount_Food')))
            .data,
        '1',
      );
      expect(find.byKey(const ValueKey('expenseCard_2')), findsOneWidget);
      expect(find.byKey(const ValueKey('expenseCard_1')), findsNothing);

      final clear = find.byKey(const Key('clearExpenseFilters'));
      await tester.ensureVisible(clear);
      await tester.tap(clear);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('expenseCard_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('expenseCard_2')), findsOneWidget);
    });

    testWidgets('export sheet offers all and this-month scopes', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(id: 1, amount: 500, merchant: 'Cafe Nero'),
              _expense(id: 2, amount: 250, merchant: 'Uber'),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('expenseExportButton')));
      await tester.pumpAndSettle();

      expect(find.text('Export expenses'), findsOneWidget);
      expect(find.text('All expenses (2)'), findsOneWidget);
      expect(find.text('This month (2)'), findsOneWidget);
      expect(find.textContaining('Current search'), findsNothing);
    });

    testWidgets('double tapping an export action invokes the platform once', (
      tester,
    ) async {
      const shareChannel = MethodChannel('dev.fluttercommunity.plus/share');
      const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
      final shareCalls = <MethodCall>[];
      final pending = <Completer<String?>>[];
      final tempDirectory = Directory.systemTemp.createTempSync(
        'expense_export_test',
      );
      addTearDown(() {
        if (tempDirectory.existsSync()) {
          tempDirectory.deleteSync(recursive: true);
        }
      });
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        shareChannel,
        (call) {
          shareCalls.add(call);
          final completer = Completer<String?>();
          pending.add(completer);
          return completer.future;
        },
      );
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        pathChannel,
        (call) async {
          if (call.method == 'getTemporaryDirectory') {
            return tempDirectory.path;
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          shareChannel,
          null,
        );
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          pathChannel,
          null,
        );
      });

      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(id: 1, amount: 500, merchant: 'Cafe Nero'),
              _expense(id: 2, amount: 250, merchant: 'Uber'),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('expenseExportButton')));
      await tester.pumpAndSettle();

      final exportAll = find.byKey(const Key('exportAllExpenses'));
      await tester.runAsync(() async {
        await tester.tap(exportAll);
        await tester.tap(exportAll, warnIfMissed: false);
        await Future<void>.delayed(const Duration(milliseconds: 150));
      });
      await tester.pump();
      expect(tempDirectory.listSync(), isNotEmpty);
      expect(find.text('Could not export expenses.'), findsNothing);
      expect(shareCalls, hasLength(1));

      pending.single.complete('shared');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('export sheet includes the active search scope', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(id: 1, amount: 500, merchant: 'Cafe Nero'),
              _expense(id: 2, amount: 250, merchant: 'Uber'),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'cafe');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('expenseExportButton')));
      await tester.pumpAndSettle();

      expect(find.text('Current search (1)'), findsOneWidget);
    });

    testWidgets('the export sheet copies a text summary', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(id: 1, amount: 500, merchant: 'Cafe Nero'),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('expenseExportButton')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('copyExpenseSummary')));
      await tester.pumpAndSettle();

      expect(copied, contains('Expenses: 1'));
      expect(copied, contains('Total: ₹500.00'));
      expect(copied, contains('Top category: Food'));
      expect(find.text('Expense summary copied.'), findsOneWidget);
    });

    testWidgets('the export sheet can copy the CSV to the clipboard', (
      tester,
    ) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(id: 1, amount: 500, merchant: 'Cafe Nero'),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('expenseExportButton')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('copyExpenseCsv')));
      await tester.pumpAndSettle();

      expect(copied, isNotNull);
      expect(copied!.startsWith('﻿'), isTrue);
      expect(copied, contains('Cafe Nero'));
      expect(find.textContaining('copied as CSV'), findsOneWidget);
    });

    testWidgets('export sheet offers the filtered current view', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [
              _expense(id: 1, amount: 500, merchant: 'Cafe Nero'),
              _expense(
                id: 2,
                amount: 250,
                merchant: 'Uber',
                category: 'Travel',
              ),
            ],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      final travel = find.byKey(const Key('expenseCategory_Travel'));
      await tester.ensureVisible(travel);
      await tester.tap(travel);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('expenseExportButton')));
      await tester.pumpAndSettle();

      expect(find.text('Current view (1)'), findsOneWidget);
    });

    testWidgets('deletes an expense after confirmation', (tester) async {
      final deleted = <int>[];
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [_expense(id: 1, amount: 500, merchant: 'Cafe')],
          ),
          deleteExpenseProvider.overrideWith((ref, id) async {
            deleted.add(id);
          }),
        ]),
      );
      await tester.pumpAndSettle();

      final deleteButton = find.byKey(const Key('deleteExpense_1'));
      await tester.ensureVisible(deleteButton);
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();

      expect(find.text('Delete Expense?'), findsOneWidget);
      expect(find.textContaining('Cafe'), findsWidgets);

      await tester.tap(find.byKey(const Key('confirmDeleteExpense')));
      await tester.pumpAndSettle();

      expect(deleted, [1]);
      expect(find.text('Expense deleted.'), findsOneWidget);
    });

    testWidgets('cancelling the delete dialog keeps the expense', (
      tester,
    ) async {
      final deleted = <int>[];
      await tester.pumpWidget(
        _wrap([
          expenseListProvider.overrideWith(
            (ref) async => [_expense(id: 2, amount: 90, merchant: 'Metro')],
          ),
          deleteExpenseProvider.overrideWith((ref, id) async {
            deleted.add(id);
          }),
        ]),
      );
      await tester.pumpAndSettle();

      final deleteButton = find.byKey(const Key('deleteExpense_2'));
      await tester.ensureVisible(deleteButton);
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(deleted, isEmpty);
      expect(find.text('Metro'), findsWidgets);
    });
  });
}
