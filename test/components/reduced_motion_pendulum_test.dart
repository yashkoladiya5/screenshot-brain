import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_pendulum_wave_loader.dart';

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
  testWidgets('SbPendulumWaveLoader holds its release pose with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbPendulumWaveLoader(width: 200, height: 120), disableAnimations: true),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbPendulumWaveLoader oscillates with motion on', (tester) async {
    await tester.pumpWidget(
      _host(const SbPendulumWaveLoader(width: 200, height: 120), disableAnimations: false),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
