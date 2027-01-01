import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_interactive_globe_widget.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for the interactive globe: frozen with reduced motion and
/// spinning when motion is on.
void main() {
  testWidgets('SbInteractiveGlobeWidget freezes with motion off', (tester) async {
    await tester.pumpWidget(
      _host(const SbInteractiveGlobeWidget(radius: 100), disableAnimations: true),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbInteractiveGlobeWidget spins with motion on', (tester) async {
    await tester.pumpWidget(
      _host(const SbInteractiveGlobeWidget(radius: 100), disableAnimations: false),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
