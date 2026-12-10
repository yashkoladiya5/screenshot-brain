import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_expanding_cards.dart';

/// A valid 1x1 transparent PNG, enough for Image to decode in tests.
final Uint8List _pixel = Uint8List.fromList(const <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, //
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, //
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, //
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41, //
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, //
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, //
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, //
  0x42, 0x60, 0x82,
]);

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbExpandingCards renders every title', (tester) async {
    await tester.pumpWidget(
      _host(
        SbExpandingCards(
          items: [
            SbExpandingCardItem(title: 'One', image: MemoryImage(_pixel)),
            SbExpandingCardItem(
              title: 'Two',
              subtitle: 'Second card',
              image: MemoryImage(_pixel),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('One'), findsWidgets);
    expect(find.text('Two'), findsWidgets);
  });

  testWidgets('SbExpandingCards selects a tapped card', (tester) async {
    await tester.pumpWidget(
      _host(
        SbExpandingCards(
          items: [
            SbExpandingCardItem(title: 'One', image: MemoryImage(_pixel)),
            SbExpandingCardItem(title: 'Two', image: MemoryImage(_pixel)),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Two').first);
    await tester.pumpAndSettle();
    final node = tester.getSemantics(find.bySemanticsLabel('Two'));
    expect(node.hasFlag(SemanticsFlag.isSelected), isTrue);
  });

  testWidgets('SbExpandingCards labels cards with their subtitle', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbExpandingCards(
          items: [
            SbExpandingCardItem(
              title: 'One',
              subtitle: 'First card',
              image: MemoryImage(_pixel),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('One. First card'), findsOneWidget);
  });

  testWidgets('SbExpandingCards stays still with reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(400, 400),
            disableAnimations: true,
          ),
          child: Scaffold(
            body: Center(
              child: SbExpandingCards(
                items: [
                  SbExpandingCardItem(
                    title: 'One',
                    image: MemoryImage(_pixel),
                  ),
                  SbExpandingCardItem(
                    title: 'Two',
                    image: MemoryImage(_pixel),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Two').first);
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
