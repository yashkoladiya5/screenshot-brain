import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_liquid_slider.dart';

Widget _host(Widget child, {required bool disableAnimations}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(400, 400),
        disableAnimations: disableAnimations,
      ),
      child: Scaffold(body: Center(child: SizedBox(width: 240, child: child))),
    ),
  );
}

void main() {
  testWidgets('SbLiquidSlider freezes its idle wobble with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbLiquidSlider(value: 0.4, onChanged: (_) {}),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbLiquidSlider still reports drag updates with motion off', (
    tester,
  ) async {
    double? latest;
    await tester.pumpWidget(
      _host(
        SbLiquidSlider(value: 0.2, onChanged: (value) => latest = value),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(SbLiquidSlider), const Offset(80, 0));
    await tester.pump();

    expect(latest, isNotNull);
    expect(latest, greaterThan(0.2));
  });
}
