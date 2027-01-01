import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_circular_liquid_progress.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for circular liquid progress: frozen with reduced motion and
/// animating when motion is on.
void main() {
  testWidgets('SbCircularLiquidProgress freezes with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbCircularLiquidProgress(progress: 0.5, size: 100),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbCircularLiquidProgress animates with motion on', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbCircularLiquidProgress(progress: 0.5, size: 100),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
