import 'dart:ui' show CheckedState;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_radio_button.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbRadioButton reports the tapped value', (tester) async {
    String? selected;
    await tester.pumpWidget(
      _host(
        SbRadioButton<String>(
          label: 'Weekly',
          subtitle: 'Every Monday',
          value: 'weekly',
          groupValue: 'daily',
          onChanged: (value) => selected = value,
        ),
      ),
    );
    await tester.tap(find.text('Weekly'));
    expect(selected, 'weekly');
  });

  testWidgets('SbRadioButton ignores taps when disabled', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(
        SbRadioButton<String>(
          label: 'Weekly',
          value: 'weekly',
          groupValue: 'daily',
          enabled: false,
          onChanged: (_) => calls++,
        ),
      ),
    );
    await tester.tap(find.text('Weekly'));
    expect(calls, 0);
  });

  testWidgets('SbRadioButton announces checked state and label', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbRadioButton<String>(
          label: 'Weekly',
          subtitle: 'Every Monday',
          value: 'weekly',
          groupValue: 'weekly',
          onChanged: _noop,
        ),
      ),
    );
    final node = tester.getSemantics(find.byType(SbRadioButton<String>));
    expect(node.flagsCollection.isChecked, CheckedState.isTrue);
    expect(node.label, 'Weekly. Every Monday');
  });
}

void _noop(String? value) {}
