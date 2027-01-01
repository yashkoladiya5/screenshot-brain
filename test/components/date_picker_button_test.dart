import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_date_picker_button.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

/// Widget tests for the date picker button: placeholder/formatting, clear,
/// disabled state, swapped window and semantic label.
void main() {
  testWidgets('shows the placeholder when no date is selected', (tester) async {
    await tester.pumpWidget(
      _host(
        SbDatePickerButton(
          selectedDate: null,
          placeholder: 'Pick a day',
          onDateSelected: (_) {},
        ),
      ),
    );
    expect(find.text('Pick a day'), findsOneWidget);
    expect(find.byIcon(Icons.close_rounded), findsNothing);
  });

  testWidgets('formats the selected date and fires onClear', (tester) async {
    var cleared = 0;
    await tester.pumpWidget(
      _host(
        SbDatePickerButton(
          selectedDate: DateTime(2025, 3, 5),
          onDateSelected: (_) {},
          onClear: () => cleared++,
        ),
      ),
    );
    expect(find.text('Mar 5, 2025'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();
    expect(cleared, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('disabled button dims and does not open the picker',
      (tester) async {
    await tester.pumpWidget(
      _host(
        SbDatePickerButton(
          selectedDate: null,
          enabled: false,
          onDateSelected: (_) {},
        ),
      ),
    );
    await tester.tap(find.byType(SbDatePickerButton));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsNothing);
    final opacity = tester.widget<Opacity>(
      find.descendant(
        of: find.byType(SbDatePickerButton),
        matching: find.byType(Opacity),
      ),
    );
    expect(opacity.opacity, 0.5);
  });

  testWidgets('tapping opens the date picker; a reversed window is swapped',
      (tester) async {
    await tester.pumpWidget(
      _host(
        SbDatePickerButton(
          selectedDate: DateTime(2025, 1, 1),
          firstDate: DateTime(2026, 1, 1),
          lastDate: DateTime(2024, 1, 1),
          onDateSelected: (_) {},
        ),
      ),
    );
    await tester.tap(find.byType(SbDatePickerButton));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsNothing);
  });

  testWidgets('announces the configured semantic label', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        SbDatePickerButton(
          selectedDate: DateTime(2025, 12, 31),
          semanticLabel: 'Statement date',
          onDateSelected: (_) {},
        ),
      ),
    );
    expect(find.bySemanticsLabel(RegExp('Statement date')), findsOneWidget);
    handle.dispose();
  });
}
