import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_confetti_button.dart';
import 'package:screenshot_brain/core/components/sb_confetti_overlay.dart';
import 'package:screenshot_brain/core/components/sb_expanding_search.dart';
import 'package:screenshot_brain/core/components/sb_particle_explosion.dart';
import 'package:screenshot_brain/core/components/sb_particle_explosion_button.dart';
import 'package:screenshot_brain/core/components/sb_water_ripple_effect.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Reduced-motion tests across confetti, particle, water ripple and expanding
/// search widgets: no bursts/ripples, single fire, palette tolerance and snap
/// open.
void main() {
  testWidgets('SbConfettiButton skips its burst with motion off', (
    tester,
  ) async {
    var presses = 0;
    await tester.pumpWidget(
      _host(
        SbConfettiButton(
          onPressed: () => presses++,
          child: const Text('Go'),
        ),
        disableAnimations: true,
      ),
    );
    await tester.tap(find.byType(ElevatedButton));
    await tester.pumpAndSettle();
    expect(presses, 1);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbConfettiOverlay stays still with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbConfettiOverlay(
          isPlaying: true,
          child: SizedBox(width: 100, height: 100),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbParticleExplosionButton fires once with motion off', (
    tester,
  ) async {
    var presses = 0;
    await tester.pumpWidget(
      _host(
        SbParticleExplosionButton(
          onPressed: () => presses++,
          child: const Text('Boom'),
        ),
        disableAnimations: true,
      ),
    );
    await tester.tap(find.byType(SbParticleExplosionButton));
    await tester.pumpAndSettle();
    expect(presses, 1);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbParticleExplosion tolerates an empty palette with motion off', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbParticleExplosion(
          onTap: () => taps++,
          particleColors: const [],
          child: const Text('Tap'),
        ),
        disableAnimations: true,
      ),
    );
    await tester.tap(find.byType(SbParticleExplosion));
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbWaterRippleEffect adds no ripples with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbWaterRippleEffect(child: SizedBox(width: 100, height: 100)),
        disableAnimations: true,
      ),
    );
    await tester.tap(find.byType(SbWaterRippleEffect));
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbExpandingSearch snaps open with motion off', (tester) async {
    await tester.pumpWidget(
      _host(const SbExpandingSearch(), disableAnimations: true),
    );
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
