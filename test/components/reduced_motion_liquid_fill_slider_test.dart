import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_liquid_fill_slider.dart';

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
  testWidgets('SbLiquidFillSlider freezes its surface with motion off', (tester) async {
    await tester.pumpWidget(
      _host(const SbLiquidFillSlider(width: 220), disableAnimations: true),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbLiquidFillSlider waves with motion on', (tester) async {
    await tester.pumpWidget(
      _host(const SbLiquidFillSlider(width: 220), disableAnimations: false),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('SbLiquidFillSlider still drags with motion off', (tester) async {
    double? latest;
    await tester.pumpWidget(
      _host(
        SbLiquidFillSlider(width: 220, onChanged: (value) => latest = value),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(SbLiquidFillSlider), const Offset(60, 0));
    await tester.pump(const Duration(seconds: 3));
    expect(latest, isNotNull);
  });
}
