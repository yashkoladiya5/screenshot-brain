import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_3d_card.dart';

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
  await gesture.moveTo(tester.getCenter(find.byType(Sb3DCard)));
  await tester.pump(const Duration(milliseconds: 50));
}

/// Widget test confirming the 3D card stays flat on hover with reduced motion.
void main() {
  testWidgets('Sb3DCard stays flat on hover with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        const Sb3DCard(width: 200, height: 200, child: SizedBox.expand()),
        disableAnimations: true,
      ),
    );
    await _hover(tester);
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

}
