import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_interactive_black_hole.dart';
import 'package:screenshot_brain/core/components/sb_interactive_hologram.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for interactive hologram hover/settle and black hole rendering
/// with motion off and zero count.
void main() {
  testWidgets('SbInteractiveHologram renders its child and responds to hover', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbInteractiveHologram(
          width: 200,
          height: 200,
          child: Text('HOLO CONTENT'),
        ),
      ),
    );
    expect(find.text('HOLO CONTENT'), findsOneWidget);

    final gesture = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
    );
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await gesture.moveTo(tester.getCenter(find.byType(SbInteractiveHologram)));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbInteractiveHologram settles with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbInteractiveHologram(
          width: 200,
          height: 200,
          child: Text('HOLO CONTENT'),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbInteractiveBlackHole animates and tolerates a zero count', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 300,
          height: 300,
          child: SbInteractiveBlackHole(particleCount: 0),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    // The particle field repeats forever, so pump a fixed window instead of
    // pumpAndSettle.
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbInteractiveBlackHole renders with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 300,
          height: 300,
          child: SbInteractiveBlackHole(particleCount: 30),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
