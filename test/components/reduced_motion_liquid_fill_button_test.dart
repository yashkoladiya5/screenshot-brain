import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_liquid_fill_button.dart';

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
  testWidgets('SbLiquidFillButton holds its wave with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        SbLiquidFillButton(text: 'Hold', onFilled: () {}),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbLiquidFillButton waves with motion on', (tester) async {
    await tester.pumpWidget(
      _host(
        SbLiquidFillButton(text: 'Hold', onFilled: () {}),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
