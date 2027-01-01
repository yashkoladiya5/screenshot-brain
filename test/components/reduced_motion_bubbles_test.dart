import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_floating_physics_bubbles.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for floating physics bubbles: settling with reduced motion and
/// floating when motion is on.
void main() {
  testWidgets('SbFloatingPhysicsBubbles settle with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbFloatingPhysicsBubbles(bubbleCount: 4),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbFloatingPhysicsBubbles float with motion on', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbFloatingPhysicsBubbles(bubbleCount: 4),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
