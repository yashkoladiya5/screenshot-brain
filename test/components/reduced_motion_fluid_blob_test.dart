import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_interactive_fluid_blob.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for the interactive fluid blob: frozen with reduced motion and
/// moving when motion is on.
void main() {
  testWidgets('SbInteractiveFluidBlob freezes with motion off', (tester) async {
    await tester.pumpWidget(
      _host(const SbInteractiveFluidBlob(size: 120), disableAnimations: true),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbInteractiveFluidBlob moves with motion on', (tester) async {
    await tester.pumpWidget(
      _host(const SbInteractiveFluidBlob(size: 120), disableAnimations: false),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
