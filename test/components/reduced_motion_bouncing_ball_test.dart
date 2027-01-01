import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_bouncing_ball_loader.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for the bouncing ball loader: reduced-motion settle, looping
/// motion, NaN bounce height and size clamping.
void main() {
  testWidgets('SbBouncingBallLoader settles with motion off', (tester) async {
    await tester.pumpWidget(
      _host(const SbBouncingBallLoader(), disableAnimations: true),
    );
    // The controller parks on a still mid-bounce frame instead of looping,
    // so the widget tree must go quiet after the first pump.
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbBouncingBallLoader keeps looping with motion on', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbBouncingBallLoader(), disableAnimations: false),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    // A repeating controller keeps scheduling frames indefinitely.
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('SbBouncingBallLoader tolerates a NaN bounce height', (
    tester,
  ) async {
    // The < 0 guard let NaN through into the layout box (NaN < 0 is false).
    await tester.pumpWidget(
      _host(const SbBouncingBallLoader(bounceHeight: double.nan)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbBouncingBallLoader clamps a NaN size', (tester) async {
    await tester.pumpWidget(
      _host(const SbBouncingBallLoader(size: double.nan)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });
}