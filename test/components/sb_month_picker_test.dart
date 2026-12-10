import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_month_picker.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbMonthPicker renders the year and all twelve months', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbMonthPicker(
          initialDate: DateTime(2024, 5),
          onMonthSelected: (_) {},
        ),
      ),
    );
    expect(find.text('2024'), findsOneWidget);
    for (final month in [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ]) {
      expect(find.text(month), findsOneWidget);
    }
  });

  testWidgets('SbMonthPicker reports the selected month', (tester) async {
    DateTime? selected;
    await tester.pumpWidget(
      _host(
        SbMonthPicker(
          initialDate: DateTime(2024, 5),
          onMonthSelected: (date) => selected = date,
        ),
      ),
    );
    await tester.tap(find.text('Apr'));
    expect(selected, DateTime(2024, 4));
  });

  testWidgets('SbMonthPicker ignores months outside its bounds', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(
        SbMonthPicker(
          initialDate: DateTime(2024, 3),
          firstDate: DateTime(2024, 3),
          lastDate: DateTime(2024, 6),
          onMonthSelected: (_) => calls++,
        ),
      ),
    );
    await tester.tap(find.text('Feb'));
    expect(calls, 0);
    await tester.tap(find.text('Apr'));
    expect(calls, 1);
  });

  testWidgets('SbMonthPicker clamps an initial date outside its bounds', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbMonthPicker(
          initialDate: DateTime(2020, 1),
          firstDate: DateTime(2024, 3),
          onMonthSelected: (_) {},
        ),
      ),
    );
    expect(find.text('2024'), findsOneWidget);
  });

  testWidgets('SbMonthPicker clamps year navigation to the bounds', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbMonthPicker(
          initialDate: DateTime(2024, 3),
          firstDate: DateTime(2024, 3),
          onMonthSelected: (_) {},
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.chevron_left_rounded));
    await tester.pumpAndSettle();
    expect(find.text('2024'), findsOneWidget);
    expect(find.text('2023'), findsNothing);
  });

  testWidgets('SbMonthPicker exposes month tiles to semantics', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbMonthPicker(
          initialDate: DateTime(2024, 3),
          onMonthSelected: (_) {},
        ),
      ),
    );
    expect(find.bySemanticsLabel('Mar 2024'), findsOneWidget);
  });
}
