import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_liquid_swipe_page.dart';

Widget _host({bool disableAnimations = false}) => MaterialApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: disableAnimations,
      ),
      child: const Scaffold(
        body: SbLiquidSwipePage(
          nextChild: Center(child: Text('Next')),
          child: Center(child: Text('First')),
        ),
      ),
    ),
  ),
);

/// Widget tests for the liquid swipe page: edge drag reveal, short-drag snap
/// back and reduced-motion snapping.
void main() {
  testWidgets('dragging from the right edge reveals the next page',
      (tester) async {
    await tester.pumpWidget(_host());
    expect(find.text('First'), findsOneWidget);
    expect(find.text('Next'), findsNothing);

    final gesture = await tester.startGesture(const Offset(790, 300));
    await gesture.moveBy(const Offset(-150, 0));
    await tester.pump();
    expect(find.text('Next'), findsOneWidget);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a short drag snaps back and hides the next page',
      (tester) async {
    await tester.pumpWidget(_host());
    final gesture = await tester.startGesture(const Offset(790, 300));
    await gesture.moveBy(const Offset(-120, 0));
    await tester.pump();
    expect(find.text('Next'), findsOneWidget);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('Next'), findsNothing);
  });

  testWidgets('reduced motion snaps without the liquid tween', (tester) async {
    await tester.pumpWidget(_host(disableAnimations: true));
    final gesture = await tester.startGesture(const Offset(790, 300));
    await gesture.moveBy(const Offset(-120, 0));
    await tester.pump();
    expect(find.text('Next'), findsOneWidget);

    await gesture.up();
    await tester.pump();
    expect(find.text('Next'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
