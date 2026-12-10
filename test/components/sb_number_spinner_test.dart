import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_number_spinner.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbNumberSpinner shows its initial value', (tester) async {
    await tester.pumpWidget(
      _host(SbNumberSpinner(initialValue: 7, onChanged: (_) {})),
    );
    expect(find.text('7'), findsOneWidget);
  });

  testWidgets('SbNumberSpinner increments and decrements by step', (
    tester,
  ) async {
    final values = <int>[];
    await tester.pumpWidget(
      _host(
        SbNumberSpinner(
          initialValue: 10,
          step: 5,
          onChanged: values.add,
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.remove_rounded));
    await tester.pump();
    expect(values, [15, 10]);
    expect(find.text('10'), findsOneWidget);
  });

  testWidgets('SbNumberSpinner stops at the upper bound', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(
        SbNumberSpinner(
          initialValue: 100,
          max: 100,
          onChanged: (_) => calls++,
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pump();
    expect(calls, 0);
    expect(find.text('100'), findsOneWidget);
  });

  testWidgets('SbNumberSpinner clamps typed values on submit', (tester) async {
    final values = <int>[];
    await tester.pumpWidget(
      _host(
        SbNumberSpinner(
          initialValue: 10,
          max: 100,
          onChanged: values.add,
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), '999');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(values, [100]);
    expect(find.text('100'), findsOneWidget);
  });

  testWidgets('SbNumberSpinner restores the old value for invalid text', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(
        SbNumberSpinner(
          initialValue: 42,
          onChanged: (_) => calls++,
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'abc');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(calls, 0);
    expect(find.text('42'), findsOneWidget);
  });
}
