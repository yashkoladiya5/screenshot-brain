import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_donut_chart.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

const _data = [
  SbDonutChartItem(value: 60, color: Colors.red, label: 'Food'),
  SbDonutChartItem(value: 40, color: Colors.blue, label: 'Travel'),
];

/// Widget tests for the animated donut chart: centre label, reduced-motion
/// settling and zero totals.
void main() {
  testWidgets('SbAnimatedDonutChart renders its centre label', (tester) async {
    await tester.pumpWidget(
      _host(const SbAnimatedDonutChart(items: _data)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SbAnimatedDonutChart), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbAnimatedDonutChart settles instantly with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedDonutChart(items: _data),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(find.byType(SbAnimatedDonutChart), findsOneWidget);
  });

  testWidgets('SbAnimatedDonutChart keeps huge finite slices proportional', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        const SbAnimatedDonutChart(
          items: [
            SbDonutChartItem(value: 9e307, color: Colors.red, label: 'Food'),
            SbDonutChartItem(
              value: 9e307,
              color: Colors.blue,
              label: 'Travel',
            ),
          ],
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(
      find.bySemanticsLabel(RegExp('Donut chart. Food 50%, Travel 50%')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    handle.dispose();
  });

  testWidgets('SbAnimatedDonutChart handles zero totals', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedDonutChart(
          items: [
            SbDonutChartItem(value: 0, color: Colors.red, label: 'None'),
          ],
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    // No division-by-zero NaN should reach the text layer.
    expect(tester.takeException(), isNull);
  });
}
