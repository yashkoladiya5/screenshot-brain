import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_shimmer_skeleton.dart';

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

void main() {
  testWidgets('shimmer skeleton freezes when motion is disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedShimmerSkeleton(width: 160, height: 20),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('shimmer skeleton animates when motion is allowed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedShimmerSkeleton(width: 160, height: 20),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('shimmer skeleton exposes its label', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedShimmerSkeleton(
          width: 160,
          height: 20,
          semanticLabel: 'Loading rows',
        ),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Loading rows'), findsOneWidget);
  });
}
