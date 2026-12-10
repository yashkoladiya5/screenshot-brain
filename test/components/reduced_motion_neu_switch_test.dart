import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_neu_switch.dart';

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
  testWidgets('SbNeuSwitch snaps to its new value with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(SbNeuSwitch(value: false, onChanged: (_) {}), disableAnimations: true),
    );
    await tester.pumpWidget(
      _host(SbNeuSwitch(value: true, onChanged: (_) {}), disableAnimations: true),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbNeuSwitch reports taps with motion off', (tester) async {
    bool? next;
    await tester.pumpWidget(
      _host(
        SbNeuSwitch(value: false, onChanged: (value) => next = value),
        disableAnimations: true,
      ),
    );
    await tester.tap(find.byType(SbNeuSwitch));
    await tester.pumpAndSettle();
    expect(next, isTrue);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbNeuSwitch animates when motion is allowed', (tester) async {
    await tester.pumpWidget(
      _host(SbNeuSwitch(value: false, onChanged: (_) {}), disableAnimations: false),
    );
    await tester.pumpWidget(
      _host(SbNeuSwitch(value: true, onChanged: (_) {}), disableAnimations: false),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
