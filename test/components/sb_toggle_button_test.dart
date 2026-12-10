import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_toggle_button.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbToggleButton reports selection and taps', (tester) async {
    bool? next;
    await tester.pumpWidget(
      _host(
        SbToggleButton(
          isSelected: false,
          semanticLabel: 'Show archived',
          onToggle: (value) => next = value,
          child: const Text('Archived'),
        ),
      ),
    );
    await tester.tap(find.text('Archived'));
    expect(next, isTrue);
    final node = tester.getSemantics(find.byType(SbToggleButton));
    expect(node.flagsCollection.isSelected, Tristate.isFalse);
  });

  testWidgets('SbToggleButton ignores taps when disabled', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(
        SbToggleButton(
          isSelected: false,
          enabled: false,
          onToggle: (_) => calls++,
          child: const Text('Archived'),
        ),
      ),
    );
    await tester.tap(find.text('Archived'));
    expect(calls, 0);
  });
}
