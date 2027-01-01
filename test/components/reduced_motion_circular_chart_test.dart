import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_circular_chart.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

const _data = [
  SbCircularChartData(value: 3, color: Colors.red, label: 'Food'),
  SbCircularChartData(value: 1, color: Colors.blue, label: 'Travel'),
];

/// Widget tests for the circular chart: reduced-motion settle, animated sweep
/// and summary semantics.
void main() {
  testWidgets('SbCircularChart settles immediately with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbCircularChart(data: _data),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    // No pending frames means the progress animation never ran.
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(find.byType(CustomPaint), findsWidgets);
  });

  testWidgets('SbCircularChart animates its sweep when motion is allowed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbCircularChart(data: _data),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('SbCircularChart exposes a summary semantics label', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbCircularChart(data: _data),
        disableAnimations: true,
      ),
    );
    expect(
      find.bySemanticsLabel(RegExp('Chart. Food 75%, Travel 25%')),
      findsOneWidget,
    );
  });
}
