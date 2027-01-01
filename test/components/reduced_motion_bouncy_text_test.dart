import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_bouncy_text.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for bouncy text: skipped autoplay bounce with reduced motion,
/// rest characters and replay when motion is allowed.
void main() {
  testWidgets('SbBouncyText skips its autoplay bounce with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbBouncyText(text: 'Hello'), disableAnimations: true),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbBouncyText renders every character at rest with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbBouncyText(text: 'Hi'), disableAnimations: true),
    );
    await tester.pumpAndSettle();
    expect(find.text('H'), findsOneWidget);
    expect(find.text('i'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbBouncyText replays its bounce when motion is allowed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbBouncyText(text: 'Hi'), disableAnimations: false),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
