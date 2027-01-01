import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_glow_button.dart';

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

/// Widget tests for the glow button: glow loop stopped with reduced motion,
/// animated when allowed and onPressed still firing.
void main() {
  testWidgets('SbGlowButton stops its glow loop when motion is disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbGlowButton(onPressed: () {}, child: const Text('Glow')),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbGlowButton animates when motion is allowed', (tester) async {
    await tester.pumpWidget(
      _host(
        SbGlowButton(onPressed: () {}, child: const Text('Glow')),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('SbGlowButton still fires onPressed', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbGlowButton(onPressed: () => taps++, child: const Text('Glow')),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Glow'));
    expect(taps, 1);
  });
}
