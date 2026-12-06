import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_glowing_border_card.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets('SbGlowingBorderCard freezes with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbGlowingBorderCard(
          width: 180,
          height: 220,
          child: Text('Card'),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbGlowingBorderCard glows with motion on', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbGlowingBorderCard(
          width: 180,
          height: 220,
          child: Text('Card'),
        ),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
