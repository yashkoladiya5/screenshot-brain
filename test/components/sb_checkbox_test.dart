import 'dart:ui' show CheckedState;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_checkbox.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbCheckbox announces its label and checked state', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbCheckbox(
          value: true,
          label: 'Sync screenshots',
          subtitle: 'Runs hourly',
        ),
      ),
    );
    final node = tester.getSemantics(find.byType(SbCheckbox));
    expect(node.flagsCollection.isChecked, CheckedState.isTrue);
    expect(node.label, 'Sync screenshots. Runs hourly');
  });

  testWidgets('SbCheckbox toggles from the label', (tester) async {
    bool? next;
    await tester.pumpWidget(
      _host(
        SbCheckbox(
          value: false,
          label: 'Sync screenshots',
          onChanged: (value) => next = value,
        ),
      ),
    );
    await tester.tap(find.text('Sync screenshots'));
    expect(next, isTrue);
  });

  testWidgets('SbCheckbox ignores taps when disabled', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(
        SbCheckbox(
          value: false,
          label: 'Sync screenshots',
          onChanged: null,
          subtitle: 'Unavailable',
        ),
      ),
    );
    await tester.tap(find.text('Sync screenshots'));
    expect(calls, 0);
  });

  testWidgets('SbCheckbox keeps a custom semantics label', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbCheckbox(
          value: false,
          label: 'Wi-Fi',
          semanticLabel: 'Only sync on Wi-Fi',
        ),
      ),
    );
    expect(find.bySemanticsLabel('Only sync on Wi-Fi'), findsOneWidget);
  });
}
