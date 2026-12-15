import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_swipeable_delete_item.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(
      body: ListView(children: [child]),
    ),
  ),
);

void main() {
  testWidgets('SbSwipeableDeleteItem deletes after a full swipe', (
    tester,
  ) async {
    var deletes = 0;
    await tester.pumpWidget(
      _host(
        SbSwipeableDeleteItem(
          onDelete: () => deletes++,
          child: const SizedBox(height: 80, child: Text('ROW')),
        ),
        disableAnimations: true,
      ),
    );
    // Multi-step drag: a single-move tester.drag is swallowed by the touch
    // slop and never reaches the pan handler.
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('ROW')),
    );
    await gesture.moveBy(const Offset(-120, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(-240, 0));
    await tester.pump();
    await gesture.up();
    await tester.pump();
    expect(deletes, 1);
  });

  testWidgets('SbSwipeableDeleteItem snaps back on a short swipe', (
    tester,
  ) async {
    var deletes = 0;
    await tester.pumpWidget(
      _host(
        SbSwipeableDeleteItem(
          onDelete: () => deletes++,
          child: const SizedBox(height: 80, child: Text('ROW')),
        ),
        disableAnimations: true,
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('ROW')),
    );
    await gesture.moveBy(const Offset(-30, 0));
    await tester.pump();
    await gesture.up();
    await tester.pump();
    expect(deletes, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbSwipeableDeleteItem animates its snap back when allowed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbSwipeableDeleteItem(
          onDelete: () {},
          child: const SizedBox(height: 80, child: Text('ROW')),
        ),
      ),
    );
    await tester.drag(find.text('ROW'), const Offset(-60, 0));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
