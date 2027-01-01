import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_quantum_particle_text.dart';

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

Finder _paints(WidgetTester tester) => find.descendant(
  of: find.byType(SbQuantumParticleText),
  matching: find.byType(CustomPaint),
);

/// Widget tests for quantum particle text: button semantics, tap particle
/// toggle, reduced motion and fontSize fallback/reset.
void main() {
  testWidgets('renders the text with a button semantic label', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(const SbQuantumParticleText(text: 'QUANTUM')),
    );
    expect(find.text('QUANTUM'), findsOneWidget);
    expect(find.bySemanticsLabel('QUANTUM'), findsOneWidget);
    expect(_paints(tester), findsNothing);
    handle.dispose();
  });

  testWidgets('tap generates and toggles the particle cloud', (tester) async {
    await tester.pumpWidget(
      _host(const SbQuantumParticleText(text: 'QUANTUM')),
    );

    await tester.tap(find.byType(SbQuantumParticleText));
    await tester.pump(const Duration(milliseconds: 50));
    expect(_paints(tester), findsWidgets);

    // Tapping again toggles the explosion state without clearing particles.
    await tester.tap(find.byType(SbQuantumParticleText));
    await tester.pump(const Duration(milliseconds: 50));
    expect(_paints(tester), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion keeps the readable text and skips particles',
      (tester) async {
    await tester.pumpWidget(
      _host(
        const SbQuantumParticleText(text: 'QUANTUM'),
        disableAnimations: true,
      ),
    );
    await tester.tap(find.byType(SbQuantumParticleText));
    await tester.pump(const Duration(milliseconds: 50));
    expect(_paints(tester), findsNothing);
    expect(find.text('QUANTUM'), findsOneWidget);
  });

  testWidgets('falls back on a bad fontSize and resets on text change',
      (tester) async {
    await tester.pumpWidget(
      _host(const SbQuantumParticleText(text: 'A', fontSize: -10)),
    );
    await tester.tap(find.byType(SbQuantumParticleText));
    await tester.pump(const Duration(milliseconds: 50));
    expect(_paints(tester), findsWidgets);

    await tester.pumpWidget(
      _host(const SbQuantumParticleText(text: 'B', fontSize: 24)),
    );
    await tester.pump();
    expect(_paints(tester), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
