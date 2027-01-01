import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_spotlight_card.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget test confirming the animated spotlight card stays dark with reduced
/// motion.
void main() {
  testWidgets('SbAnimatedSpotlightCard stays dark with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedSpotlightCard(
          width: 200,
          height: 120,
          child: SizedBox.expand(),
        ),
        disableAnimations: true,
      ),
    );
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await tester.pump();
    await gesture.moveTo(tester.getCenter(find.byType(SbAnimatedSpotlightCard)));
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
