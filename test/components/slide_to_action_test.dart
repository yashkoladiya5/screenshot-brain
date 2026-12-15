import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_slide_to_action.dart';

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
  testWidgets('SbSlideToAction completes after a long slide', (tester) async {
    var completed = 0;
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 320,
          child: SbSlideToAction(onActionCompleted: () => completed++),
        ),
        disableAnimations: true,
      ),
    );
    // Only the thumb is draggable; start the gesture on it.
    final thumb = tester.getTopLeft(find.byType(SbSlideToAction)) +
        const Offset(30, 30);
    final gesture = await tester.startGesture(thumb);
    await gesture.moveBy(const Offset(150, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(150, 0));
    await tester.pump();
    await gesture.up();
    await tester.pump();
    expect(completed, 1);
  });

  testWidgets('SbSlideToAction does not complete on a short slide', (
    tester,
  ) async {
    var completed = 0;
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 320,
          child: SbSlideToAction(onActionCompleted: () => completed++),
        ),
        disableAnimations: true,
      ),
    );
    final thumb = tester.getTopLeft(find.byType(SbSlideToAction)) +
        const Offset(30, 30);
    final gesture = await tester.startGesture(thumb);
    await gesture.moveBy(const Offset(40, 0));
    await tester.pump();
    await gesture.up();
    await tester.pump();
    expect(completed, 0);
  });

  testWidgets('SbSlideToAction ignores slides after completion', (
    tester,
  ) async {
    var completed = 0;
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 320,
          child: SbSlideToAction(onActionCompleted: () => completed++),
        ),
        disableAnimations: true,
      ),
    );
    for (var i = 0; i < 2; i++) {
      final thumb = tester.getTopLeft(find.byType(SbSlideToAction)) +
          const Offset(30, 30);
      final gesture = await tester.startGesture(thumb);
      await gesture.moveBy(const Offset(150, 0));
      await tester.pump();
      await gesture.moveBy(const Offset(150, 0));
      await tester.pump();
      await gesture.up();
      await tester.pump();
    }
    expect(completed, 1);
  });
}
