import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_interactive_fluid_mesh.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for the interactive fluid mesh: frozen with reduced motion and
/// rippling when motion is on.
void main() {
  testWidgets('SbInteractiveFluidMesh freezes with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbInteractiveFluidMesh(width: 200, height: 200),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbInteractiveFluidMesh ripples with motion on', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbInteractiveFluidMesh(width: 200, height: 200),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
