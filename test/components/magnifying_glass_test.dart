import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_magnifying_glass.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: SizedBox(width: 200, height: 200, child: child),
    ),
  ),
);

/// Widget tests for the magnifying glass: press/release visibility and hiding
/// when the drag leaves bounds.
void main() {
  testWidgets('shows the magnifier while pressed and hides on release',
      (tester) async {
    await tester.pumpWidget(
      _host(
        const SbMagnifyingGlass(
          radius: 40,
          child: SizedBox.expand(child: ColoredBox(color: Colors.blue)),
        ),
      ),
    );
    expect(find.byType(BackdropFilter), findsNothing);

    final center = tester.getCenter(find.byType(SbMagnifyingGlass));
    final gesture = await tester.startGesture(center);
    await gesture.moveBy(const Offset(5, 10));
    await tester.pump();
    expect(find.byType(BackdropFilter), findsOneWidget);

    await gesture.up();
    await tester.pump();
    expect(find.byType(BackdropFilter), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hides the magnifier when the drag leaves the widget bounds',
      (tester) async {
    await tester.pumpWidget(
      _host(
        const SbMagnifyingGlass(
          radius: 40,
          child: SizedBox.expand(child: ColoredBox(color: Colors.blue)),
        ),
      ),
    );
    final center = tester.getCenter(find.byType(SbMagnifyingGlass));
    final gesture = await tester.startGesture(center);
    await gesture.moveBy(const Offset(5, 10));
    await tester.pump();
    expect(find.byType(BackdropFilter), findsOneWidget);

    await gesture.moveBy(const Offset(300, 0));
    await tester.pump();
    expect(find.byType(BackdropFilter), findsNothing);

    await gesture.up();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
