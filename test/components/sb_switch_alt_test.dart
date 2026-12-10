import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_switch_alt.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbSwitchAlt toggles and exposes its label', (tester) async {
    bool? next;
    await tester.pumpWidget(
      _host(
        SbSwitchAlt(
          value: false,
          semanticLabel: 'Wi-Fi sync',
          onChanged: (value) => next = value,
        ),
      ),
    );
    await tester.tap(find.byType(SbSwitchAlt));
    expect(next, isTrue);
    expect(find.bySemanticsLabel('Wi-Fi sync'), findsOneWidget);
  });

  testWidgets('SbSwitchAlt ignores taps when disabled', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(
        SbSwitchAlt(value: false, enabled: false, onChanged: (_) => calls++),
      ),
    );
    await tester.tap(find.byType(SbSwitchAlt));
    expect(calls, 0);
  });
}
