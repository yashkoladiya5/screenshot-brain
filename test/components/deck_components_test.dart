import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_liquid_swipe_cards.dart';
import 'package:screenshot_brain/core/components/sb_swipeable_deck.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for swipeable deck widgets: liquid swipe cards,
/// reduced-motion instant swap and empty-deck tolerance.
void main() {
  testWidgets('SbLiquidSwipeCards advances through cards on swipe', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbLiquidSwipeCards(
          cards: const [
            ColoredBox(color: Colors.red, child: Text('CARD A')),
            ColoredBox(color: Colors.blue, child: Text('CARD B')),
          ],
          colors: const [Colors.red, Colors.blue],
        ),
      ),
    );
    expect(find.text('CARD A'), findsWidgets);

    await tester.fling(find.text('CARD A').first, const Offset(-300, 0), 1200);
    await tester.pumpAndSettle();
    expect(find.text('CARD B'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbLiquidSwipeCards swaps instantly with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbLiquidSwipeCards(
          cards: const [
            ColoredBox(color: Colors.red, child: Text('CARD A')),
            ColoredBox(color: Colors.blue, child: Text('CARD B')),
          ],
          colors: const [Colors.red, Colors.blue],
        ),
        disableAnimations: true,
      ),
    );
    await tester.fling(find.text('CARD A').first, const Offset(-300, 0), 1200);
    await tester.pump();
    expect(find.text('CARD B'), findsWidgets);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbSwipeableDeck cycles cards on swipe', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbSwipeableDeck(
          cards: [
            ColoredBox(color: Colors.red, child: Text('DECK 1')),
            ColoredBox(color: Colors.blue, child: Text('DECK 2')),
          ],
        ),
      ),
    );
    expect(find.text('DECK 2'), findsOneWidget);
    await tester.fling(find.text('DECK 2'), const Offset(300, 0), 1200);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbSwipeableDeck tolerates an empty deck', (tester) async {
    await tester.pumpWidget(_host(const SbSwipeableDeck(cards: [])));
    expect(tester.takeException(), isNull);
  });
}
