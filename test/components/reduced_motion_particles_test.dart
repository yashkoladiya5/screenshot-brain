import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_particles_background.dart';

Widget _host(Widget child, {required bool disableAnimations}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(400, 400),
        disableAnimations: disableAnimations,
      ),
      child: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets('SbParticlesBackground settles when motion is disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbParticlesBackground(
          particleCount: 8,
          child: SizedBox.expand(),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbParticlesBackground keeps moving when motion is allowed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbParticlesBackground(
          particleCount: 8,
          child: SizedBox.expand(),
        ),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('SbParticlesBackground renders its child', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbParticlesBackground(
          child: Center(child: Text('content')),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('content'), findsOneWidget);
  });
}
