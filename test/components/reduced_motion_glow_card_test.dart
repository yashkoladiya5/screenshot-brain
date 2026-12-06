import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_glow_card.dart';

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
  testWidgets('SbGlowCard stops its idle glow when motion is disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbGlowCard(
          width: 200,
          height: 120,
          child: SizedBox.expand(),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbGlowCard keeps its ambient loop when motion is allowed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbGlowCard(
          width: 200,
          height: 120,
          child: SizedBox.expand(),
        ),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
