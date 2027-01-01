import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_3d_flip_card.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 600),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for the animated 3D flip card under reduced motion: instant back
/// face, animated flip when allowed and toggle-button semantics.
void main() {
  testWidgets('SbAnimated3DFlipCard shows the back instantly with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbAnimated3DFlipCard(
          front: Text('FRONT'),
          back: Text('BACK'),
        ),
        disableAnimations: true,
      ),
    );
    expect(find.text('FRONT'), findsOneWidget);
    await tester.tap(find.text('FRONT'));
    await tester.pump();
    expect(find.text('BACK'), findsOneWidget);
    expect(find.text('FRONT'), findsNothing);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbAnimated3DFlipCard animates the flip when motion is allowed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbAnimated3DFlipCard(
          front: Text('FRONT'),
          back: Text('BACK'),
        ),
        disableAnimations: false,
      ),
    );
    await tester.tap(find.text('FRONT'));
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpAndSettle();
    expect(find.text('BACK'), findsOneWidget);
  });

  testWidgets('SbAnimated3DFlipCard is announced as a toggle button', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        const SbAnimated3DFlipCard(
          front: Text('FRONT'),
          back: Text('BACK'),
        ),
        disableAnimations: true,
      ),
    );
    expect(find.bySemanticsLabel(RegExp('Flip card')), findsOneWidget);
    semantics.dispose();
  });
}
