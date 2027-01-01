import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/theme/app_theme.dart';
import 'package:screenshot_brain/features/categories/providers/category_provider.dart';
import 'package:screenshot_brain/features/categories/screens/categories_screen.dart';

/// Widget tests for the categories screen: usage-ordered listing and the sort
/// menu tracking its selection.
void main() {
  Widget wrap(ProviderContainer container) => UncontrolledProviderScope(
    container: container,
    child: MaterialApp(
      theme: ScreenshotBrainTheme.light,
      home: const CategoriesScreen(),
    ),
  );

  ProviderContainer container() {
    final c = ProviderContainer(
      overrides: [
        categoryCountsProvider.overrideWith(
          (ref) async => const {'Travel': 5, 'Bills': 1},
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  testWidgets('lists categories by usage by default', (tester) async {
    await tester.pumpWidget(wrap(container()));
    await tester.pumpAndSettle();

    final travel = tester.getTopLeft(find.text('Travel'));
    final bills = tester.getTopLeft(find.text('Bills'));
    expect(travel.dx, lessThan(bills.dx));
  });

  testWidgets('offers a sort menu and tracks its selection', (tester) async {
    final c = container();
    await tester.pumpWidget(wrap(c));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('categorySortMenu')), findsOneWidget);
    expect(c.read(categorySortByNameProvider), isFalse);
  });
}
