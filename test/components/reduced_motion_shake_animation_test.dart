import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_shake_animation.dart';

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
  testWidgets('SbShakeAnimation settles immediately with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbShakeAnimation(
          shake: true,
          child: SizedBox(width: 40, height: 40),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbShakeAnimation does not restart a shake with motion off', (
    tester,
  ) async {
    const child = SizedBox(width: 40, height: 40);
    await tester.pumpWidget(
      _host(
        const SbShakeAnimation(shake: false, child: child),
        disableAnimations: true,
      ),
    );
    await tester.pumpWidget(
      _host(
        const SbShakeAnimation(shake: true, child: child),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbShakeAnimation shakes when motion is allowed', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbShakeAnimation(
          shake: true,
          child: SizedBox(width: 40, height: 40),
        ),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
