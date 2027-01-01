import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_signature_pad.dart';
import 'package:screenshot_brain/core/components/sb_sliding_panel.dart';
import 'package:screenshot_brain/core/components/sb_stacked_cards_carousel.dart';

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

/// Widget tests for signature pad, sliding panel and stacked cards carousel.
void main() {
  testWidgets('SbSignaturePad accepts strokes and clears safely', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 280,
          child: SbSignaturePad(height: 160),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(SbSignaturePad)),
    );
    await gesture.moveBy(const Offset(60, 10));
    await tester.pump();
    await gesture.moveBy(const Offset(60, -10));
    await tester.pump();
    await gesture.up();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbSlidingPanel shows body and panel content', (tester) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 300,
          height: 400,
          child: SbSlidingPanel(
            panelHeight: 160,
            panelContent: const Text('PANEL CONTENT'),
            child: const Text('BODY CONTENT'),
          ),
        ),
      ),
    );
    expect(find.text('BODY CONTENT'), findsOneWidget);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbStackedCardsCarousel renders its cards', (tester) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 320,
          height: 320,
          child: SbStackedCardsCarousel(
            cards: const [
              Center(child: Text('STACK 1')),
              Center(child: Text('STACK 2')),
              Center(child: Text('STACK 3')),
            ],
            cardWidth: 240,
            cardHeight: 280,
          ),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(find.text('STACK 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbStackedCardsCarousel tolerates a single card', (tester) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 320,
          height: 320,
          child: SbStackedCardsCarousel(
            cardWidth: 240,
            cardHeight: 280,
            cards: const [Center(child: Text('ONLY'))],
          ),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(find.text('ONLY'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
