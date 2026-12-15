import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_scratch_card.dart';
import 'package:screenshot_brain/core/components/sb_physics_confetti_button.dart';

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
  testWidgets('SbAnimatedScratchCard reveals the prize after scratching', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedScratchCard(
          width: 280,
          height: 160,
          overlay: ColoredBox(color: Colors.grey),
          child: Center(child: Text('PRIZE')),
        ),
      ),
    );
    expect(find.text('PRIZE'), findsOneWidget);

    await tester.drag(find.byType(SbAnimatedScratchCard), const Offset(60, 0));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbAnimatedScratchCard ignores NaN drag positions', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedScratchCard(
          width: 280,
          height: 160,
          overlay: ColoredBox(color: Colors.grey),
          child: Center(child: Text('PRIZE')),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(SbAnimatedScratchCard)),
    );
    // Synthetic drag with no movement must not poison the stroke list.
    await gesture.moveBy(const Offset(0, 0));
    await gesture.up();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbPhysicsConfettiButton fires its action with motion off', (
    tester,
  ) async {
    var pressed = 0;
    await tester.pumpWidget(
      _host(
        SbPhysicsConfettiButton(
          onPressed: () => pressed++,
          child: const Text('POP'),
        ),
        disableAnimations: true,
      ),
    );
    await tester.tap(find.text('POP'));
    await tester.pump();
    expect(pressed, 1);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbPhysicsConfettiButton clamps a negative piece count', (
    tester,
  ) async {
    var pressed = 0;
    await tester.pumpWidget(
      _host(
        SbPhysicsConfettiButton(
          pieceCount: -12,
          onPressed: () => pressed++,
          child: const Text('POP'),
        ),
      ),
    );
    await tester.tap(find.text('POP'));
    await tester.pump();
    expect(pressed, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbPhysicsConfettiButton bursts when motion is allowed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbPhysicsConfettiButton(
          onPressed: () {},
          child: const Text('POP'),
        ),
      ),
    );
    await tester.tap(find.text('POP'));
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpAndSettle();
  });
}
