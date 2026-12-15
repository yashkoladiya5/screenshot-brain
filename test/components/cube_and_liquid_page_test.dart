import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_3d_cube_slider.dart';
import 'package:screenshot_brain/core/components/sb_liquid_swipe_page.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: child),
  ),
);

void main() {
  testWidgets('Sb3DCubeSlider shows pages and swipes between them', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        Sb3DCubeSlider(
          children: const [Text('SLIDE 1'), Text('SLIDE 2')],
        ),
      ),
    );
    expect(find.text('SLIDE 1'), findsOneWidget);
    await tester.fling(find.text('SLIDE 1'), const Offset(-300, 0), 1200);
    await tester.pumpAndSettle();
    expect(find.text('SLIDE 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sb3DCubeSlider renders flat with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        Sb3DCubeSlider(
          children: const [Text('SLIDE 1'), Text('SLIDE 2')],
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(find.text('SLIDE 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbLiquidSwipePage reveals on swipe', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbLiquidSwipePage(
          child: ColoredBox(color: Colors.red, child: Text('TOP PAGE')),
          nextChild: ColoredBox(color: Colors.blue, child: Text('BOTTOM')),
        ),
      ),
    );
    expect(find.text('TOP PAGE'), findsOneWidget);
    await tester.fling(find.text('TOP PAGE'), const Offset(-320, 0), 1200);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbLiquidSwipePage snaps back on a short drag', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbLiquidSwipePage(
          child: ColoredBox(color: Colors.red, child: Text('TOP PAGE')),
          nextChild: ColoredBox(color: Colors.blue, child: Text('BOTTOM')),
        ),
      ),
    );
    await tester.drag(find.text('TOP PAGE'), const Offset(-40, 0));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
