import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_glitch_text_effect.dart';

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

/// Widget tests for the glitch text effect: static mode, burst timers, reduced
/// motion and re-enabling.
void main() {
  testWidgets('static mode renders the text with no active glitch timers',
      (tester) async {
    await tester.pumpWidget(
      _host(const SbGlitchTextEffect(text: 'GLITCH', isGlitching: false)),
    );
    expect(find.text('GLITCH'), findsWidgets);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });

  testWidgets('glitching runs burst timers and stops cleanly on toggle',
      (tester) async {
    await tester.pumpWidget(
      _host(const SbGlitchTextEffect(text: 'GLITCH')),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('GLITCH'), findsWidgets);

    await tester.pumpWidget(
      _host(const SbGlitchTextEffect(text: 'GLITCH', isGlitching: false)),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion disables the glitch timers', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbGlitchTextEffect(text: 'GLITCH'),
        disableAnimations: true,
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('GLITCH'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('re-enabling glitching restarts the effect', (tester) async {
    await tester.pumpWidget(
      _host(const SbGlitchTextEffect(text: 'GLITCH', isGlitching: false)),
    );
    await tester.pump();
    await tester.pumpWidget(
      _host(const SbGlitchTextEffect(text: 'GLITCH')),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('GLITCH'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
