import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_card_stack.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

Widget _deck() => SbAnimatedCardStack(
  cards: [
    for (var i = 0; i < 4; i++)
      SizedBox.expand(child: Text('Card $i')),
  ],
  cardWidth: 220,
  cardHeight: 260,
  spacing: 12,
);

void main() {
  testWidgets('SbAnimatedCardStack exposes only the top card to semantics', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_host(_deck()));
    expect(find.bySemanticsLabel('Card 0'), findsOneWidget);
    expect(find.bySemanticsLabel('Card 1'), findsNothing);
    expect(find.bySemanticsLabel('Card 2'), findsNothing);
    final ignores = find.descendant(
      of: find.byType(SbAnimatedCardStack),
      matching: find.byType(IgnorePointer),
    );
    expect(
      tester.widgetList<IgnorePointer>(ignores).where((w) => w.ignoring).length,
      3,
    );
    semantics.dispose();
  });

  testWidgets('SbAnimatedCardStack advances on a horizontal fling', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_host(_deck()));
    await tester.fling(
      find.byType(SbAnimatedCardStack),
      const Offset(-300, 0),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Card 1'), findsOneWidget);
    expect(find.bySemanticsLabel('Card 0'), findsNothing);
    semantics.dispose();
  });

  testWidgets('SbAnimatedCardStack skips animations with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_deck(), disableAnimations: true));
    final positioned = tester.widgetList<AnimatedPositioned>(
      find.byType(AnimatedPositioned),
    );
    expect(positioned, isNotEmpty);
    expect(positioned.every((p) => p.duration == Duration.zero), isTrue);
  });

  testWidgets('SbAnimatedCardStack sanitizes invalid geometry and empty deck', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedCardStack(
          cards: [],
          cardWidth: double.nan,
          cardHeight: -10,
          spacing: double.infinity,
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(SbAnimatedCardStack)), const Size(0, 0));

    await tester.pumpWidget(
      _host(
        const SbAnimatedCardStack(
          cards: [],
          cardWidth: 200,
          cardHeight: 200,
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
