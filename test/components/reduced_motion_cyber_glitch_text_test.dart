import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_cyber_glitch_text.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

const _style = TextStyle(fontSize: 32, color: Colors.white);

/// Widget tests for cyber glitch text: static with reduced motion and animated
/// when motion is on.
void main() {
  testWidgets('SbCyberGlitchText holds still with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbCyberGlitchText(text: 'GLITCH', style: _style),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbCyberGlitchText animates with motion on', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbCyberGlitchText(text: 'GLITCH', style: _style),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
