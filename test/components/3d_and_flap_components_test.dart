import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_3d_folding_cube.dart';
import 'package:screenshot_brain/core/components/sb_morphing_card_deck.dart';
import 'package:screenshot_brain/core/components/sb_split_flap_display.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets('Sb3dFoldingCube folds instantly with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        Sb3dFoldingCube(
          size: 160,
          faces: List.generate(6, (i) => Text('FACE $i')),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sb3dFoldingCube ignores non-finite sizes', (tester) async {
    await tester.pumpWidget(
      _host(
        Sb3dFoldingCube(
          size: double.nan,
          faces: List.generate(6, (i) => Text('FACE $i')),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbMorphingCardDeck spreads and collapses on tap', (tester) async {
    await tester.pumpWidget(
      _host(
        SbMorphingCardDeck(
          cards: const [
            Card(child: Text('CARD 1')),
            Card(child: Text('CARD 2')),
          ],
        ),
      ),
    );
    await tester.tap(find.byType(SbMorphingCardDeck));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SbMorphingCardDeck));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbMorphingCardDeck renders nothing for an empty deck', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbMorphingCardDeck(cards: [])),
    );
    expect(find.byType(SbMorphingCardDeck), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbSplitFlapDisplay shows the provided characters', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbSplitFlapDisplay(text: 'AB')),
    );
    await tester.pump();
    expect(find.textContaining('A'), findsWidgets);
    expect(find.textContaining('B'), findsWidgets);
  });

  testWidgets('SbSplitFlapDisplay updates characters when the text changes', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const SbSplitFlapDisplay(text: 'AB')));
    await tester.pumpWidget(_host(const SbSplitFlapDisplay(text: 'CD')));
    await tester.pumpAndSettle();
    expect(find.textContaining('C'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
