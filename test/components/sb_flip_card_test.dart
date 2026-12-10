import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_flip_card.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbFlipCard starts on the configured face', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbFlipCard(
          front: Text('Front'),
          back: Text('Back'),
        ),
      ),
    );
    expect(find.text('Front'), findsOneWidget);
    expect(find.text('Back'), findsNothing);
  });

  testWidgets('SbFlipCard can start on the back face', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbFlipCard(
          front: Text('Front'),
          back: Text('Back'),
          initialIsFront: false,
        ),
      ),
    );
    expect(find.text('Back'), findsOneWidget);
    expect(find.text('Front'), findsNothing);
  });

  testWidgets('SbFlipCard flips on tap', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbFlipCard(
          front: Text('Front'),
          back: Text('Back'),
        ),
      ),
    );
    await tester.tap(find.byType(SbFlipCard));
    await tester.pumpAndSettle();
    expect(find.text('Back'), findsOneWidget);
  });

  testWidgets('SbFlipCard supports a vertical flip', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbFlipCard(
          front: Text('Front'),
          back: Text('Back'),
          direction: SbFlipDirection.vertical,
        ),
      ),
    );
    await tester.tap(find.byType(SbFlipCard));
    await tester.pumpAndSettle();
    expect(find.text('Back'), findsOneWidget);
  });

  testWidgets('SbFlipCard exposes a flip action to semantics', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbFlipCard(
          front: Text('Front'),
          back: Text('Back'),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Flip card'), findsOneWidget);
  });
}
