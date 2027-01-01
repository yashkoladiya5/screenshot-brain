import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_bouncing_loader.dart';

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

/// Widget tests for the bouncing loader: frame scheduling stopped with reduced
/// motion, looping when allowed and semantic label.
void main() {
  testWidgets('SbBouncingLoader stops scheduling frames when motion is off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbBouncingLoader(), disableAnimations: true),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbBouncingLoader keeps looping when motion is allowed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbBouncingLoader(), disableAnimations: false),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('SbBouncingLoader keeps its semantic label', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbBouncingLoader(semanticLabel: 'Indexing screenshots'),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Indexing screenshots'), findsOneWidget);
  });
}
