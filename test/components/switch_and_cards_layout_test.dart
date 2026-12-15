import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_checkbox_card.dart';
import 'package:screenshot_brain/core/components/sb_radio_card.dart';
import 'package:screenshot_brain/core/components/sb_switch.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbSwitch toggles and lays out under loose constraints', (
    tester,
  ) async {
    var value = false;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) => SbSwitch(
            value: value,
            label: 'Auto-scan',
            onChanged: (next) => setState(() => value = next),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Auto-scan'));
    await tester.pumpAndSettle();
    expect(value, isTrue);
  });

  testWidgets('SbSwitch ignores taps when onChanged is null', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbSwitch(value: false, label: 'Locked', onChanged: null),
      ),
    );
    await tester.tap(find.text('Locked'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbRadioCard selects its value', (tester) async {
    String? selected;
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 320,
          child: SbRadioCard<String>(
            value: 'a',
            groupValue: 'b',
            title: const Text('Option A'),
            onChanged: (value) => selected = value,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Option A'));
    await tester.pumpAndSettle();
    expect(selected, 'a');
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbCheckboxCard lays out and toggles under loose constraints', (
    tester,
  ) async {
    var value = false;
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 320,
          child: StatefulBuilder(
            builder: (context, setState) => SbCheckboxCard(
              title: const Text('Select all'),
              value: value,
              onChanged: (next) => setState(() => value = next ?? false),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Select all'));
    await tester.pump();
    expect(value, isTrue);
  });
}
