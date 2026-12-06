import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_ripple_ring_button.dart';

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
  testWidgets('SbRippleRingButton holds its rings with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        SbRippleRingButton(onPressed: () {}, child: const Icon(Icons.add)),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbRippleRingButton ripples with motion on', (tester) async {
    await tester.pumpWidget(
      _host(
        SbRippleRingButton(onPressed: () {}, child: const Icon(Icons.add)),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
