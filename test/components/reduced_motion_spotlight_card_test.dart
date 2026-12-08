import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_spotlight_card.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

Future<void> _hover(WidgetTester tester) async {
  final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await gesture.addPointer(location: Offset.zero);
  addTearDown(gesture.removePointer);
  await tester.pump();
  await gesture.moveTo(tester.getCenter(find.byType(SbSpotlightCard)));
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  testWidgets('SbSpotlightCard does not fade in with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbSpotlightCard(width: 200, height: 120, child: SizedBox.expand()),
        disableAnimations: true,
      ),
    );
    await _hover(tester);
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbSpotlightCard fades in with motion on', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbSpotlightCard(width: 200, height: 120, child: SizedBox.expand()),
        disableAnimations: false,
      ),
    );
    await _hover(tester);
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
