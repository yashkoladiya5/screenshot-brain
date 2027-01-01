import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_3d_carousel.dart';
import 'package:screenshot_brain/core/components/sb_animated_blueprint_background.dart';
import 'package:screenshot_brain/core/components/sb_animated_rating_face.dart';
import 'package:screenshot_brain/core/components/sb_confetti_popper.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for miscellaneous widgets: 3D carousel, blueprint background,
/// rating face clamping/drag and confetti popper.
void main() {
  testWidgets('Sb3DCarousel renders its items and pages', (tester) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 360,
          child: Sb3DCarousel(
            items: const [Text('CARD 1'), Text('CARD 2'), Text('CARD 3')],
          ),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(find.text('CARD 1'), findsOneWidget);
    await tester.fling(find.text('CARD 1'), const Offset(-280, 0), 1200);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbAnimatedBlueprintBackground renders its child', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 240,
          height: 200,
          child: SbAnimatedBlueprintBackground(child: Text('BLUEPRINT')),
        ),
        disableAnimations: true,
      ),
    );
    expect(find.text('BLUEPRINT'), findsOneWidget);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbAnimatedRatingFace clamps non-finite ratings', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedRatingFace(rating: double.nan),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbAnimatedRatingFace reports drag changes', (tester) async {
    final values = <double>[];
    await tester.pumpWidget(
      _host(
        SbAnimatedRatingFace(
          rating: 0.5,
          onRatingChanged: values.add,
        ),
        disableAnimations: true,
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(SbAnimatedRatingFace)),
    );
    await gesture.moveBy(const Offset(40, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(40, 0));
    await tester.pump();
    await gesture.up();
    await tester.pump();
    expect(values, isNotEmpty);
    for (final value in values) {
      expect(value, inInclusiveRange(0.0, 1.0));
    }
  });

  testWidgets('SbConfettiPopper fires onPressed with motion off', (
    tester,
  ) async {
    var pressed = 0;
    await tester.pumpWidget(
      _host(
        SbConfettiPopper(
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

  testWidgets('SbConfettiPopper clamps a negative particle count', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbConfettiPopper(
          particleCount: -10,
          onPressed: () {},
          child: const Text('POP'),
        ),
      ),
    );
    await tester.tap(find.text('POP'));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
  });
}
