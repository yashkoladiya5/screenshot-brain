import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_skeleton.dart';
import 'package:screenshot_brain/core/components/sb_skeleton_loader.dart';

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
  testWidgets('SbSkeleton freezes its pulse when motion is disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbSkeleton(width: 160, height: 20), disableAnimations: true),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbSkeleton keeps pulsing when motion is allowed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbSkeleton(width: 160, height: 20), disableAnimations: false),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('SbSkeletonLoader settles when motion is disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbSkeletonLoader(width: 120, height: 120, isCircular: true),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbSkeletonLoader keeps its semantic label', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbSkeletonLoader(
          width: 80,
          height: 80,
          semanticLabel: 'Loading avatar',
        ),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Loading avatar'), findsOneWidget);
  });
}
