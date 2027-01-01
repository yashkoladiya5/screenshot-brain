import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_liquid_swipe.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: child),
  ),
);

/// Widget tests for the liquid swipe widget: advancing pages, clamping at last
/// page, reduced-motion instant swap and rapid swipes.
void main() {
  testWidgets('SbLiquidSwipe advances to the next page on a left swipe', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbLiquidSwipe(
          pages: const [Text('P1'), Text('P2'), Text('P3')],
          colors: const [Colors.red, Colors.blue, Colors.green],
        ),
      ),
    );
    expect(find.text('P1'), findsWidgets);

    await tester.fling(find.text('P1').first, const Offset(-300, 0), 1200);
    await tester.pumpAndSettle();
    expect(find.text('P2'), findsWidgets);
  });

  testWidgets('SbLiquidSwipe clamps at the last page without looping', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbLiquidSwipe(
          pages: const [Text('P1'), Text('P2')],
          colors: const [Colors.red, Colors.blue],
          enableLoop: false,
        ),
      ),
    );
    await tester.fling(find.text('P1').first, const Offset(-300, 0), 1200);
    await tester.pumpAndSettle();
    await tester.fling(find.text('P2').first, const Offset(-300, 0), 1200);
    await tester.pumpAndSettle();
    // Still on the last page, no exception from the out-of-range branch.
    expect(find.text('P2'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbLiquidSwipe swaps pages instantly with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbLiquidSwipe(
          pages: const [Text('P1'), Text('P2')],
          colors: const [Colors.red, Colors.blue],
        ),
        disableAnimations: true,
      ),
    );
    await tester.fling(find.text('P1').first, const Offset(-300, 0), 1200);
    await tester.pump();
    expect(find.text('P2'), findsWidgets);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbLiquidSwipe survives rapid swipes without stale tweens', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbLiquidSwipe(
          pages: const [Text('P1'), Text('P2'), Text('P3')],
          colors: const [Colors.red, Colors.blue, Colors.green],
        ),
      ),
    );
    // Two quick flings: the second must not be fought by the first
    // animation's listener.
    await tester.fling(find.text('P1').first, const Offset(-300, 0), 1200);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.fling(find.text('P1').first, const Offset(-300, 0), 1200);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
