import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_pulse_button.dart';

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
  testWidgets('SbPulseButton holds still with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        SbPulseButton(onPressed: () {}, child: const Text('Pulse')),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbPulseButton pulses with motion on', (tester) async {
    await tester.pumpWidget(
      _host(
        SbPulseButton(onPressed: () {}, child: const Text('Pulse')),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('SbPulseButton still taps with motion off', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbPulseButton(onPressed: () => taps++, child: const Text('Pulse')),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pulse'));
    expect(taps, 1);
  });
}
