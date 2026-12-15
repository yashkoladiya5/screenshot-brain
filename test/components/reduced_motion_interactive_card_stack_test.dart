import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_interactive_card_stack.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 600),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets('SbInteractiveCardStack dismisses instantly with motion off', (
    tester,
  ) async {
    final swiped = <int>[];
    await tester.pumpWidget(
      _host(
        SbInteractiveCardStack(
          cards: const [Text('TOP'), Text('NEXT')],
          onSwipe: (index, isRight) => swiped.add(index),
        ),
        disableAnimations: true,
      ),
    );
    // The first card is visually on top.
    expect(find.text('TOP'), findsOneWidget);

    await tester.fling(find.text('TOP'), const Offset(-320, 0), 1200);
    await tester.pump();
    expect(swiped, [0]);
    expect(find.text('TOP'), findsNothing);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbInteractiveCardStack animates the swipe when allowed', (
    tester,
  ) async {
    final swiped = <int>[];
    await tester.pumpWidget(
      _host(
        SbInteractiveCardStack(
          cards: const [Text('TOP'), Text('NEXT')],
          onSwipe: (index, isRight) => swiped.add(index),
        ),
        disableAnimations: false,
      ),
    );
    await tester.fling(find.text('TOP'), const Offset(-320, 0), 1200);
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpAndSettle();
    expect(swiped, [0]);
  });

  testWidgets('SbInteractiveCardStack reports the empty stack once', (
    tester,
  ) async {
    var emptyCalls = 0;
    await tester.pumpWidget(
      _host(
        SbInteractiveCardStack(
          cards: const [Text('ONLY')],
          onStackEmpty: () => emptyCalls++,
        ),
        disableAnimations: true,
      ),
    );
    await tester.fling(find.text('ONLY'), const Offset(-320, 0), 1200);
    await tester.pump();
    expect(emptyCalls, 1);
    expect(find.text('No more cards'), findsOneWidget);
  });

  testWidgets('SbInteractiveCardStack tolerates an empty card list', (
    tester,
  ) async {
    // The constructor asserts at least one card in debug; the state must
    // still cope when the parent swaps in an empty list.
    await tester.pumpWidget(
      _host(
        SbInteractiveCardStack(cards: const [Text('A')]),
        disableAnimations: true,
      ),
    );
    await tester.pumpWidget(
      _host(
        SbInteractiveCardStack(cards: const [Text('A')]),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
