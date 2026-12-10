import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_number_stepper.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbNumberStepper clamps an out-of-range value', (tester) async {
    await tester.pumpWidget(
      _host(SbNumberStepper(value: 10, min: 0, max: 5, onChanged: (_) {})),
    );
    expect(find.text('5'), findsOneWidget);
  });

  testWidgets('SbNumberStepper reports clamped increments and decrements', (
    tester,
  ) async {
    final changes = <int>[];
    await tester.pumpWidget(
      _host(SbNumberStepper(value: 4, min: 0, max: 5, onChanged: changes.add)),
    );
    await tester.tap(find.bySemanticsLabel('Increase'));
    await tester.tap(find.bySemanticsLabel('Decrease'));
    expect(changes, [5, 3]);
  });

  testWidgets('SbNumberStepper does not exceed the bounds', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(
        SbNumberStepper(value: 5, min: 0, max: 5, onChanged: (_) => calls++),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Increase'));
    expect(calls, 0);
  });

  testWidgets('SbNumberStepper applies a custom step', (tester) async {
    int? next;
    await tester.pumpWidget(
      _host(
        SbNumberStepper(
          value: 0,
          min: 0,
          max: 100,
          step: 10,
          onChanged: (value) => next = value,
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Increase'));
    expect(next, 10);
  });

  testWidgets('SbNumberStepper exposes a semantic label and value', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbNumberStepper(
          value: 3,
          min: 0,
          max: 5,
          semanticLabel: 'Servings',
          onChanged: (_) {},
        ),
      ),
    );
    expect(find.bySemanticsLabel(RegExp('Servings')), findsOneWidget);
  });
}
