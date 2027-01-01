import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_checkbox.dart';
import 'package:screenshot_brain/core/components/sb_radio.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

/// Widget tests for checkbox and radio controls: loose constraints, checked
/// state and inert radio without callback.
void main() {
  testWidgets('SbCheckbox toggles under loose constraints', (tester) async {
    var value = false;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) => SbCheckbox(
            value: value,
            label: 'Remember me',
            onChanged: (next) => setState(() => value = next ?? false),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Remember me'));
    await tester.pump();
    expect(value, isTrue);
  });

  testWidgets('SbCheckbox renders a checked state safely', (tester) async {
    await tester.pumpWidget(
      _host(
        SbCheckbox(
          value: true,
          label: 'Selected',
          onChanged: (_) {},
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbRadio selects its value under loose constraints', (
    tester,
  ) async {
    String? selected;
    await tester.pumpWidget(
      _host(
        SbRadio<String>(
          value: 'a',
          groupValue: 'b',
          label: 'Option A',
          onChanged: (value) => selected = value,
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Option A'));
    await tester.pump();
    expect(selected, 'a');
  });

  testWidgets('SbRadio is inert without an onChanged callback', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbRadio<String>(
          value: 'a',
          groupValue: 'a',
          label: 'Locked option',
          onChanged: null,
        ),
      ),
    );
    await tester.tap(find.text('Locked option'), warnIfMissed: false);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
