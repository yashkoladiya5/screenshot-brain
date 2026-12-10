import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_slide_action.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets('SbSlideAction resets without a spring with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbSlideAction(
          text: 'Slide to delete',
          onSlideCompleted: () async => false,
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    final topLeft = tester.getTopLeft(find.byType(SbSlideAction));
    await tester.dragFrom(topLeft + const Offset(32, 32), const Offset(900, 0));
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbSlideAction completes on a full slide with motion off', (
    tester,
  ) async {
    var completed = 0;
    await tester.pumpWidget(
      _host(
        SbSlideAction(
          text: 'Slide to confirm',
          onSlideCompleted: () async {
            completed++;
            return true;
          },
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    final topLeft = tester.getTopLeft(find.byType(SbSlideAction));
    await tester.dragFrom(topLeft + const Offset(32, 32), const Offset(900, 0));
    await tester.pump();
    expect(completed, 1);
  });

  testWidgets('SbSlideAction animates its reset when motion is allowed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbSlideAction(
          text: 'Slide to delete',
          onSlideCompleted: () async => false,
        ),
        disableAnimations: false,
      ),
    );
    await tester.pump();
    final topLeft = tester.getTopLeft(find.byType(SbSlideAction));
    await tester.dragFrom(topLeft + const Offset(32, 32), const Offset(80, 0));
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
