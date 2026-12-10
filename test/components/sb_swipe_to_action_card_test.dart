import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_swipe_to_action_card.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

Widget _card({
  required VoidCallback onLeft,
  required VoidCallback onRight,
}) {
  return SbSwipeToActionCard(
    leftAction: const Icon(Icons.done, color: Colors.white),
    rightAction: const Icon(Icons.delete, color: Colors.white),
    onLeftSwipe: onLeft,
    onRightSwipe: onRight,
    child: const SizedBox(width: 320, height: 80),
  );
}

void main() {
  testWidgets('SbSwipeToActionCard triggers the left action on a right swipe', (
    tester,
  ) async {
    var left = 0;
    var right = 0;
    await tester.pumpWidget(
      _host(_card(onLeft: () => left++, onRight: () => right++)),
    );
    await tester.drag(find.byType(SbSwipeToActionCard), const Offset(500, 0));
    await tester.pumpAndSettle();
    expect(left, 1);
    expect(right, 0);
  });

  testWidgets('SbSwipeToActionCard triggers the right action on a left swipe', (
    tester,
  ) async {
    var left = 0;
    var right = 0;
    await tester.pumpWidget(
      _host(_card(onLeft: () => left++, onRight: () => right++)),
    );
    await tester.drag(find.byType(SbSwipeToActionCard), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(right, 1);
    expect(left, 0);
  });

  testWidgets('SbSwipeToActionCard snaps back on a short swipe', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(_card(onLeft: () => calls++, onRight: () => calls++)),
    );
    await tester.drag(find.byType(SbSwipeToActionCard), const Offset(40, 0));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbSwipeToActionCard exposes a swipe label', (tester) async {
    await tester.pumpWidget(
      _host(_card(onLeft: () {}, onRight: () {})),
    );
    expect(find.bySemanticsLabel('Swipe action card'), findsOneWidget);
  });

  testWidgets('SbSwipeToActionCard acts instantly with reduced motion', (
    tester,
  ) async {
    var left = 0;
    await tester.pumpWidget(
      _host(
        _card(onLeft: () => left++, onRight: () {}),
        disableAnimations: true,
      ),
    );
    await tester.drag(find.byType(SbSwipeToActionCard), const Offset(500, 0));
    await tester.pumpAndSettle();
    expect(left, 1);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
