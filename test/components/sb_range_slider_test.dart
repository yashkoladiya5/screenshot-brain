import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_range_slider.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbRangeSlider normalizes a reversed initial range', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbRangeSlider(
          min: 0,
          max: 10,
          initialStart: 8,
          initialEnd: 2,
          onChanged: (_) {},
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('8'), findsOneWidget);
  });

  testWidgets('SbRangeSlider clamps initial values into the range', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbRangeSlider(
          min: 0,
          max: 10,
          initialStart: -4,
          initialEnd: 42,
          onChanged: (_) {},
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('0'), findsWidgets);
    expect(find.text('10'), findsWidgets);
  });

  testWidgets('SbRangeSlider reacts to new initial values', (tester) async {
    Widget build(double start, double end) => _host(
      SbRangeSlider(
        key: const ValueKey('range'),
        min: 0,
        max: 100,
        initialStart: start,
        initialEnd: end,
        onChanged: (_) {},
      ),
    );

    await tester.pumpWidget(build(10, 20));
    expect(find.text('10'), findsOneWidget);
    expect(find.text('20'), findsOneWidget);

    await tester.pumpWidget(build(30, 40));
    expect(find.text('30'), findsOneWidget);
    expect(find.text('40'), findsOneWidget);
    expect(find.text('10'), findsNothing);
  });

  testWidgets('SbRangeSlider exposes a semantic label', (tester) async {
    await tester.pumpWidget(
      _host(
        SbRangeSlider(
          min: 0,
          max: 10,
          initialStart: 2,
          initialEnd: 6,
          semanticLabel: 'Price range',
          onChanged: (_) {},
        ),
      ),
    );
    expect(find.bySemanticsLabel(RegExp('Price range')), findsOneWidget);
  });
}
