import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_wave_slider.dart';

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
  testWidgets('SbWaveSlider does not animate at rest with motion disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbWaveSlider(value: 25, onChanged: (_) {}),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbWaveSlider still reports drag updates with motion off', (
    tester,
  ) async {
    var latest = 25.0;
    await tester.pumpWidget(
      _host(
        SbWaveSlider(value: 25, onChanged: (value) => latest = value),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(SbWaveSlider), const Offset(60, 0));
    await tester.pump();

    expect(latest, greaterThan(25));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
