import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_neon_button.dart';

Widget _host(Widget child, {required bool disableAnimations}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(400, 400),
        disableAnimations: disableAnimations,
      ),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  testWidgets('SbNeonButton holds a steady glow with motion disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbNeonButton(
          isPulsing: true,
          onPressed: () {},
          child: const Text('Neon'),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbNeonButton pulses when motion is allowed', (tester) async {
    await tester.pumpWidget(
      _host(
        SbNeonButton(
          isPulsing: true,
          onPressed: () {},
          child: const Text('Neon'),
        ),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('SbNeonButton still taps with motion disabled', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbNeonButton(
          isPulsing: true,
          onPressed: () => taps++,
          child: const Text('Neon'),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Neon'));
    expect(taps, 1);
  });
}
