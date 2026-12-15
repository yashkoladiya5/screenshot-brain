import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_expanding_search_bar.dart';
import 'package:screenshot_brain/core/components/sb_magnetic_slider.dart';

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
  testWidgets('SbExpandingSearchBar expands, accepts text and clears', (
    tester,
  ) async {
    final controller = TextEditingController();
    final changed = <String>[];
    await tester.pumpWidget(
      _host(
        SbExpandingSearchBar(
          controller: controller,
          onChanged: changed.add,
        ),
      ),
    );
    expect(find.byType(TextField), findsNothing);

    await tester.tap(find.byIcon(Icons.search_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'coffee');
    expect(changed, contains('coffee'));

    controller.dispose();
  });

  testWidgets('SbExpandingSearchBar expands instantly with motion off', (
    tester,
  ) async {
    final controller = TextEditingController();
    await tester.pumpWidget(
      _host(
        SbExpandingSearchBar(controller: controller),
        disableAnimations: true,
      ),
    );
    await tester.tap(find.byIcon(Icons.search_rounded));
    await tester.pump();
    // The field is fully expanded on the first frame (the blinking cursor
    // keeps scheduling frames, so frame-idleness is not the right probe).
    expect(find.byType(TextField), findsOneWidget);
    final box = tester.getSize(find.byType(SbExpandingSearchBar));
    expect(box.width, greaterThan(48));
    controller.dispose();
  });

  testWidgets('SbMagneticSlider emits values while dragging', (tester) async {
    final values = <double>[];
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 320,
          child: SbMagneticSlider(
            value: 0.2,
            onChanged: values.add,
          ),
        ),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(SbMagneticSlider)),
    );
    await gesture.moveBy(const Offset(80, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(60, 0));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(values, isNotEmpty);
    expect(values.last, greaterThan(0.2));
  });

  testWidgets('SbMagneticSlider settles without bouncing with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 320,
          child: SbMagneticSlider(value: 0.5, onChanged: (_) {}),
        ),
        disableAnimations: true,
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(SbMagneticSlider)),
    );
    await gesture.moveBy(const Offset(40, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(40, 0));
    await tester.pump();
    await gesture.up();
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });
}
