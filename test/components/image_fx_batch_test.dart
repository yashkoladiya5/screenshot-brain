import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_glitch_image.dart';
import 'package:screenshot_brain/core/components/sb_parallax_image.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(
      body: Center(
        child: SizedBox(width: 320, child: SingleChildScrollView(child: child)),
      ),
    ),
  ),
);

/// Widget tests for glitch and parallax images: semantics, mid-glitch disposal
/// and boundary factors.
void main() {
  testWidgets('SbGlitchImage renders with semantics and motion off', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        SbGlitchImage(
          imageProvider: const NetworkImage('https://example.invalid/x.png'),
          width: 240,
          height: 160,
          semanticLabel: 'Glitched artwork',
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(find.bySemanticsLabel(RegExp('Glitched artwork')), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('SbGlitchImage survives disposal mid-glitch', (tester) async {
    await tester.pumpWidget(
      _host(
        SbGlitchImage(
          imageProvider: const NetworkImage('https://example.invalid/x.png'),
          width: 240,
          height: 160,
          isGlitching: true,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpWidget(_host(const SizedBox()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbParallaxImage renders at boundary factors with motion off', (
    tester,
  ) async {
    for (final factor in [0.0, 0.5, 1.0]) {
      await tester.pumpWidget(
        _host(
          SizedBox(
            height: 260,
            child: SbParallaxImage(
              imageUrl: 'https://example.invalid/cover.png',
              parallaxFactor: factor,
            ),
          ),
          disableAnimations: true,
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'factor $factor');
    }
  });
}
