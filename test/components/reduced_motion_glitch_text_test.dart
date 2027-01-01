import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_glitch_text.dart';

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

/// Widget tests for glitch text under reduced motion: readable static text and
/// quiescence outside bursts.
void main() {
  testWidgets('SbGlitchText stays readable with motion disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbGlitchText(text: 'Glitch', isAnimated: true),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(find.text('Glitch'), findsWidgets);
  });

  testWidgets('SbGlitchText outside its burst is static', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbGlitchText(text: 'Static', isAnimated: false),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
