import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_interactive_pie_chart.dart';

const _data = [
  SbPieChartData(value: 50, color: Colors.red, label: 'A'),
  SbPieChartData(value: 50, color: Colors.blue, label: 'B'),
];

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

FontWeight? _labelWeight(WidgetTester tester, String label) =>
    tester.widget<Text>(find.text(label)).style?.fontWeight;

/// Widget tests for the interactive pie chart: legend/semantics, slice and hole
/// tap selection and empty data.
void main() {
  testWidgets('renders legend labels and a semantic summary', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(const SbInteractivePieChart(data: _data)),
    );
    await tester.pumpAndSettle();
    expect(find.text('A'), findsOneWidget);
    expect(find.text('B'), findsOneWidget);
    expect(find.bySemanticsLabel('Pie chart. A 50, B 50'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('tapping a slice selects it and tapping outside clears it',
      (tester) async {
    await tester.pumpWidget(
      _host(const SbInteractivePieChart(data: _data)),
    );
    await tester.pumpAndSettle();
    final chart = find.byType(SbInteractivePieChart);
    final origin = tester.getTopLeft(chart);
    // Center of the 200px chart is at (100, 100); tap the 3 o'clock segment
    // (slice 0 spans 12 o'clock clockwise over the whole right side).
    await tester.tapAt(origin + const Offset(170, 100));
    await tester.pumpAndSettle();
    expect(_labelWeight(tester, 'A'), FontWeight.bold);
    expect(_labelWeight(tester, 'B'), FontWeight.normal);

    // Tap the square's corner — inside the box but outside the circle.
    await tester.tapAt(origin + const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(_labelWeight(tester, 'A'), FontWeight.normal);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping the donut hole clears the selection', (tester) async {
    await tester.pumpWidget(
      _host(const SbInteractivePieChart(data: _data, donutWidth: 40)),
    );
    await tester.pumpAndSettle();
    final chart = find.byType(SbInteractivePieChart);
    final origin = tester.getTopLeft(chart);
    await tester.tapAt(origin + const Offset(170, 100));
    await tester.pumpAndSettle();
    expect(_labelWeight(tester, 'A'), FontWeight.bold);

    // The center hole is inside the inner radius (60px) — tapping it clears.
    await tester.tapAt(origin + const Offset(100, 100));
    await tester.pumpAndSettle();
    expect(_labelWeight(tester, 'A'), FontWeight.normal);
  });

  testWidgets('empty data renders safely', (tester) async {
    await tester.pumpWidget(
      _host(const SbInteractivePieChart(data: [])),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SbInteractivePieChart), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
