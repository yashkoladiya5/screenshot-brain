import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_quantum_particle_text.dart';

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
  testWidgets('SbQuantumParticleText stays static with motion off', (tester) async {
    await tester.pumpWidget(
      _host(const SbQuantumParticleText(text: 'Q'), disableAnimations: true),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('tapping does not start motion when disabled', (tester) async {
    await tester.pumpWidget(
      _host(const SbQuantumParticleText(text: 'Q'), disableAnimations: true),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SbQuantumParticleText));
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
