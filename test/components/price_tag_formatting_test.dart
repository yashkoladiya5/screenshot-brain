import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_price_tag.dart';

Widget _host(Widget child) =>
    MaterialApp(home: Scaffold(body: Center(child: child)));

/// Widget tests for price tag formatting: thousands grouping, hidden original
/// price, discount announcement and non-finite price handling.
void main() {
  testWidgets('SbPriceTag groups thousands and drops whole-number decimals', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const SbPriceTag(price: 1234)));
    expect(find.text('\$1,234'), findsOneWidget);

    await tester.pumpWidget(_host(const SbPriceTag(price: 1234.5)));
    expect(find.text('\$1,234.50'), findsOneWidget);
  });

  testWidgets('SbPriceTag hides the original price when it is not higher', (
    tester,
  ) async {
    // A "sale" price that is not below the original must not show a
    // strikethrough.
    await tester.pumpWidget(
      _host(const SbPriceTag(price: 10, originalPrice: 5)),
    );
    expect(find.text('\$10'), findsOneWidget);
    expect(find.text('\$5'), findsNothing);
  });

  testWidgets('SbPriceTag announces the discount to screen readers', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(const SbPriceTag(price: 5, originalPrice: 10)),
    );
    expect(find.bySemanticsLabel('Price \$5, originally \$10'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('SbPriceTag treats a non-finite price as zero', (tester) async {
    await tester.pumpWidget(_host(const SbPriceTag(price: double.nan)));
    expect(find.text('\$0'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}