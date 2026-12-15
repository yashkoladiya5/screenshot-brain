import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_swipeable_cards.dart';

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
  testWidgets('SbSwipeableCards dismisses instantly with motion off', (
    tester,
  ) async {
    final swipes = <int>[];
    await tester.pumpWidget(
      _host(
        SbSwipeableCards(
          cards: const [Text('CARD A'), Text('CARD B')],
          onSwiped: (index, direction) => swipes.add(index),
        ),
        disableAnimations: true,
      ),
    );

    await tester.fling(find.text('CARD A'), const Offset(-300, 0), 1200);
    await tester.pump();
    expect(swipes, [0]);
    expect(find.text('CARD A'), findsNothing);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbSwipeableCards animates the dismissal when motion is allowed', (
    tester,
  ) async {
    final swipes = <int>[];
    await tester.pumpWidget(
      _host(
        SbSwipeableCards(
          cards: const [Text('CARD A'), Text('CARD B')],
          onSwiped: (index, direction) => swipes.add(index),
        ),
        disableAnimations: false,
      ),
    );

    await tester.fling(find.text('CARD A'), const Offset(-300, 0), 1200);
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpAndSettle();
    expect(swipes, [0]);
  });

  testWidgets('SbSwipeableCards reports the empty stack exactly once', (
    tester,
  ) async {
    var emptyCalls = 0;
    await tester.pumpWidget(
      _host(
        SbSwipeableCards(
          cards: const [Text('ONLY CARD')],
          onStackEmpty: () => emptyCalls++,
        ),
        disableAnimations: true,
      ),
    );
    await tester.fling(find.text('ONLY CARD'), const Offset(-300, 0), 1200);
    await tester.pump();
    expect(emptyCalls, 1);
    expect(find.text('All caught up!'), findsOneWidget);
  });
}
