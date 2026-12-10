import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_3d_flip_card.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets('Sb3DFlipCard starts on its front face', (tester) async {
    await tester.pumpWidget(
      _host(
        const Sb3DFlipCard(
          front: Text('Front'),
          back: Text('Back'),
        ),
      ),
    );
    expect(find.text('Front'), findsOneWidget);
    expect(find.text('Back'), findsNothing);
  });

  testWidgets('Sb3DFlipCard flips to the back on tap', (tester) async {
    await tester.pumpWidget(
      _host(
        const Sb3DFlipCard(
          front: Text('Front'),
          back: Text('Back'),
        ),
      ),
    );
    await tester.tap(find.byType(Sb3DFlipCard));
    await tester.pumpAndSettle();
    expect(find.text('Front'), findsNothing);
    expect(find.text('Back'), findsOneWidget);
  });

  testWidgets('Sb3DFlipCard exposes a flip action to semantics', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const Sb3DFlipCard(
          front: Text('Front'),
          back: Text('Back'),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Flip card'), findsOneWidget);
  });

  testWidgets('Sb3DFlipCard flips instantly with reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const Sb3DFlipCard(
          front: Text('Front'),
          back: Text('Back'),
        ),
        disableAnimations: true,
      ),
    );
    await tester.tap(find.byType(Sb3DFlipCard));
    await tester.pumpAndSettle();
    expect(find.text('Back'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
