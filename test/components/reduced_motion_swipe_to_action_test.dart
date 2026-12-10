import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_swipe_to_action.dart';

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
  testWidgets('SbSwipeToAction snaps its reveal with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbSwipeToAction(
          rightActions: [
            SbSwipeActionData(
              label: 'Delete',
              icon: Icons.delete,
              color: Colors.red,
              onTap: () {},
            ),
          ],
          child: const SizedBox(width: 300, height: 80),
        ),
        disableAnimations: true,
      ),
    );
    await tester.drag(find.byType(SbSwipeToAction), const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(find.text('Delete'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbSwipeToAction runs a revealed action with motion off', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbSwipeToAction(
          rightActions: [
            SbSwipeActionData(
              label: 'Delete',
              icon: Icons.delete,
              color: Colors.red,
              onTap: () => taps++,
            ),
          ],
          child: const SizedBox(width: 300, height: 80),
        ),
        disableAnimations: true,
      ),
    );
    await tester.drag(find.byType(SbSwipeToAction), const Offset(-200, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbSwipeToAction animates its reveal when motion is allowed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbSwipeToAction(
          rightActions: [
            SbSwipeActionData(
              label: 'Delete',
              icon: Icons.delete,
              color: Colors.red,
              onTap: () {},
            ),
          ],
          child: const SizedBox(width: 300, height: 80),
        ),
        disableAnimations: false,
      ),
    );
    await tester.drag(find.byType(SbSwipeToAction), const Offset(-200, 0));
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
