import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_switch_alt.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbSwitchAlt toggles on tap', (tester) async {
    var value = false;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) => SbSwitchAlt(
            value: value,
            onChanged: (next) => setState(() => value = next),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(SbSwitchAlt));
    await tester.pumpAndSettle();
    expect(value, isTrue);
  });

  testWidgets('SbSwitchAlt ignores taps while disabled', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(
        SbSwitchAlt(
          value: false,
          enabled: false,
          onChanged: (_) => calls++,
        ),
      ),
    );
    await tester.tap(find.byType(SbSwitchAlt));
    await tester.pumpAndSettle();
    expect(calls, 0);
  });

  testWidgets('SbSwitchAlt is announced as a toggled control', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        SbSwitchAlt(
          value: true,
          semanticLabel: 'Wi-Fi only',
          onChanged: (_) {},
        ),
      ),
    );
    expect(find.bySemanticsLabel(RegExp('Wi-Fi only')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('SbSwitchAlt tolerates non-finite and tiny dimensions', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbSwitchAlt(
          value: true,
          width: double.nan,
          height: 2,
          onChanged: (_) {},
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
