import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_parallax_cards.dart';
import 'package:screenshot_brain/core/components/sb_parallax_scroll_list.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: child),
  ),
);

/// Widget tests for parallax components: scroll list items/missing titles,
/// static reduced-motion image, cards paging and empty list.
void main() {
  testWidgets('SbParallaxScrollList renders items and tolerates missing titles',
      (tester) async {
    await tester.pumpWidget(
      _host(
        const SbParallaxScrollList(
          imageUrls: [
            'https://example.invalid/one.png',
            'https://example.invalid/two.png',
          ],
          titles: ['Only one title'],
          itemHeight: 180,
        ),
      ),
    );
    expect(find.text('Only one title'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbParallaxScrollList renders a static image with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbParallaxScrollList(
          imageUrls: ['https://example.invalid/one.png'],
          titles: ['Title'],
          itemHeight: 180,
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    // The Flow-based parallax delegate must be bypassed entirely.
    expect(find.byType(Flow), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbParallaxCards shows cards and pages between them', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbParallaxCards(
          height: 300,
          cards: [
            const SbParallaxCardData(
              title: 'CARD ONE',
              subtitle: 'sub',
              imageUrl: 'https://example.invalid/one.png',
              overlayColor: Colors.black54,
            ),
            const SbParallaxCardData(
              title: 'CARD TWO',
              subtitle: 'sub',
              imageUrl: 'https://example.invalid/two.png',
              overlayColor: Colors.black54,
            ),
          ],
        ),
      ),
    );
    expect(find.text('CARD ONE'), findsOneWidget);
    await tester.fling(find.text('CARD ONE'), const Offset(-300, 0), 1200);
    await tester.pumpAndSettle();
    expect(find.text('CARD TWO'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbParallaxCards renders nothing for an empty list', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbParallaxCards(cards: [])),
    );
    expect(tester.takeException(), isNull);
  });
}
