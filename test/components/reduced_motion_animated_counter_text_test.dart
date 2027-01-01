import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_counter_text.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for animated counter text: reduced-motion jump, semantic target
/// and count-up when motion is allowed.
void main() {
  testWidgets('SbAnimatedCounterText jumps straight to its value with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbAnimatedCounterText(value: 0), disableAnimations: true),
    );
    await tester.pumpWidget(
      _host(const SbAnimatedCounterText(value: 42), disableAnimations: true),
    );
    await tester.pumpAndSettle();
    expect(find.text('42'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbAnimatedCounterText exposes the target value to semantics', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbAnimatedCounterText(value: 7), disableAnimations: true),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.byType(SbAnimatedCounterText)),
      matchesSemantics(label: '7', isLiveRegion: true),
    );
  });

  testWidgets('SbAnimatedCounterText counts up when motion is allowed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbAnimatedCounterText(value: 0), disableAnimations: false),
    );
    await tester.pumpWidget(
      _host(const SbAnimatedCounterText(value: 10), disableAnimations: false),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
