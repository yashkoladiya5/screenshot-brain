import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_glitch_text.dart';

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

/// Widget tests for glitch text: semantic label, burst layers, reduced motion
/// and mid-burst reset.
void main() {
  testWidgets('static text renders one layer with a semantic label',
      (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(const SbGlitchText(text: 'GLITCH', isAnimated: false)),
    );
    expect(find.text('GLITCH'), findsOneWidget);
    expect(find.bySemanticsLabel('GLITCH'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('a burst adds glitch layers and clears them afterwards',
      (tester) async {
    await tester.pumpWidget(
      _host(
        const SbGlitchText(
          text: 'GLITCH',
          glitchInterval: Duration(milliseconds: 250),
        ),
      ),
    );
    // Let the clamped minimum interval elapse so the burst starts.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('GLITCH'), findsWidgets);
    expect(
      find.text('GLITCH').evaluate().length,
      greaterThan(1),
    );

    // Let the burst finish.
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('GLITCH'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion never starts a burst', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbGlitchText(
          text: 'GLITCH',
          glitchInterval: Duration(milliseconds: 250),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('GLITCH'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('toggling animation off mid-burst resets the layers',
      (tester) async {
    await tester.pumpWidget(
      _host(
        const SbGlitchText(
          text: 'GLITCH',
          glitchInterval: Duration(milliseconds: 250),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('GLITCH').evaluate().length, greaterThan(1));

    await tester.pumpWidget(
      _host(
        const SbGlitchText(
          text: 'GLITCH',
          isAnimated: false,
          glitchInterval: Duration(milliseconds: 250),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('GLITCH'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
