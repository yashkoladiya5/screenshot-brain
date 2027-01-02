import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_price_tag.dart';
import 'package:screenshot_brain/core/components/sb_price_text.dart';
import 'package:screenshot_brain/core/components/sb_pricing_card.dart';
import 'package:screenshot_brain/core/components/sb_rating_display.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(
      body: Center(
        child: SizedBox(width: 320, child: SingleChildScrollView(child: child)),
      ),
    ),
  ),
);

/// Widget tests for pricing widgets: price tag/strikethrough, price text,
/// pricing card features/badge and rating display.
void main() {
  testWidgets('SbPriceTag shows price and strikethrough original', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbPriceTag(price: 499, originalPrice: 999),
      ),
    );
    expect(find.textContaining('499'), findsOneWidget);
    expect(find.textContaining('999'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbPriceText renders an amount without crashing', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbPriceText(amount: 1234.5),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.textContaining('1,234'), findsWidgets);
  });

  testWidgets('SbPriceText sanitizes non-finite amounts and padded codes', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbPriceText(amount: double.nan, currencyCode: ' inr '),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.textContaining('NaN'), findsNothing);
    expect(find.textContaining('₹0.00'), findsOneWidget);
  });

  testWidgets('SbPricingCard lists its features and popular badge', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbPricingCard(
          title: 'Pro',
          price: '299',
          features: ['Unlimited scans', 'Cloud sync', 'Priority OCR'],
          isPopular: true,
          onActionTap: () {},
        ),
      ),
    );
    expect(find.text('Pro'), findsOneWidget);
    expect(find.text('Unlimited scans'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbRatingDisplay renders stars and review count', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        const SbRatingDisplay(rating: 3.5, reviewsCount: 42),
      ),
    );
    expect(find.textContaining('42'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Rated|rating|3.5', caseSensitive: false)),
      findsOneWidget,
    );
    semantics.dispose();
  });
}
