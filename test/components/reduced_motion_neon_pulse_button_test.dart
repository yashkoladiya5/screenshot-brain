import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_neon_pulse_button.dart';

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
  testWidgets('SbNeonPulseButton stops its idle glow with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(SbNeonPulseButton(onTap: () {}), disableAnimations: true),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbNeonPulseButton still fires taps with motion off', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(SbNeonPulseButton(onTap: () => taps++), disableAnimations: true),
    );
    await tester.tap(find.byType(SbNeonPulseButton));
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbNeonPulseButton keeps pulsing when motion is allowed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(SbNeonPulseButton(onTap: () {}), disableAnimations: false),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
