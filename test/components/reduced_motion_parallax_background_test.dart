import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_parallax_background.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: child),
  ),
);

void main() {
  testWidgets('SbParallaxBackground stays put with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbParallaxBackground(
          background: ColoredBox(color: Colors.black),
          middleground: ColoredBox(color: Colors.blueGrey),
          foreground: SizedBox.expand(),
        ),
        disableAnimations: true,
      ),
    );
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await tester.pump();
    await gesture.moveTo(
      tester.getCenter(find.byType(SbParallaxBackground)),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
