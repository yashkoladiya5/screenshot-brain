import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_particle_explosion.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: disableAnimations,
      ),
      child: Scaffold(body: Center(child: child)),
    ),
  ),
);

// The button always carries one bump Transform.scale; particle children
// add one Transform.translate each during the animation.
int _transformCount(WidgetTester tester) => find
    .descendant(
      of: find.byType(SbParticleExplosion),
      matching: find.byType(Transform),
    )
    .evaluate()
    .length;

/// Widget tests for particle explosion: tap animation, reduced-motion tap,
/// empty palette and zero count.
void main() {
  testWidgets('tap fires onTap and animates particles', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbParticleExplosion(
          onTap: () => taps++,
          child: const Icon(Icons.star),
        ),
      ),
    );
    expect(_transformCount(tester), 1);

    await tester.tap(find.byType(SbParticleExplosion));
    await tester.pump();
    expect(taps, 1);
    await tester.pump(const Duration(milliseconds: 200));
    expect(_transformCount(tester), greaterThan(1));

    await tester.pumpAndSettle();
    expect(_transformCount(tester), 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion fires onTap without particles', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbParticleExplosion(
          onTap: () => taps++,
          child: const Icon(Icons.star),
        ),
        disableAnimations: true,
      ),
    );
    await tester.tap(find.byType(SbParticleExplosion));
    await tester.pump();
    expect(taps, 1);
    expect(_transformCount(tester), 1);
  });

  testWidgets('empty palette and zero count degrade gracefully',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbParticleExplosion(
          onTap: () => taps++,
          particleColors: const [],
          particleCount: 0,
          child: const Icon(Icons.star),
        ),
      ),
    );
    await tester.tap(find.byType(SbParticleExplosion));
    await tester.pump();
    expect(taps, 1);
    expect(_transformCount(tester), 1);
    expect(tester.takeException(), isNull);
  });
}
