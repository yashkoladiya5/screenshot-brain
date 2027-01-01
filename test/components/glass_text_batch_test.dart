import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_glass_container.dart';
import 'package:screenshot_brain/core/components/sb_gradient_text.dart';
import 'package:screenshot_brain/core/components/sb_glow_text.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: SizedBox(width: 320, child: SingleChildScrollView(child: child)),
    ),
  ),
);

/// Widget tests for glass container, gradient text and glow text rendering.
void main() {
  testWidgets('SbGlassContainer renders its child', (tester) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 200,
          height: 120,
          child: SbGlassContainer(child: Center(child: Text('GLASS'))),
        ),
      ),
    );
    expect(find.text('GLASS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbGradientText renders its label', (tester) async {
    await tester.pumpWidget(
      _host(
        SbGradientText(
          'Gradient',
          gradient: const LinearGradient(
            colors: [Colors.red, Colors.blue],
          ),
        ),
      ),
    );
    expect(find.text('Gradient'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbGlowText renders its label', (tester) async {
    await tester.pumpWidget(
      _host(SbGlowText('Glowing', glowColor: Colors.blueAccent)),
    );
    expect(find.text('Glowing'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
