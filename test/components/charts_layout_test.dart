import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_bar_chart_3d.dart';
import 'package:screenshot_brain/core/components/sb_gauge_chart.dart';
import 'package:screenshot_brain/core/components/sb_interactive_pie_chart.dart';
import 'package:screenshot_brain/core/components/sb_radar_chart.dart';
import 'package:screenshot_brain/core/components/sb_timeline_vertical.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: SizedBox(
        width: 320,
        height: 520,
        child: SingleChildScrollView(child: child),
      ),
    ),
  ),
);

/// Widget tests for chart widgets: gauge, 3D bar, radar, interactive pie and
/// vertical timeline rendering.
void main() {
  testWidgets('SbGaugeChart renders values across the range', (tester) async {
    for (final value in [0.0, 0.25, 0.5, 1.0]) {
      await tester.pumpWidget(
        _host(SbGaugeChart(value: value, size: 180)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull, reason: 'value $value');
    }
  });

  testWidgets('SbBarChart3D renders bars and tolerates a zero max', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbBarChart3D(
          maxValue: 0,
          data: [
            SbBarChart3DData(label: 'A', value: 0),
            SbBarChart3DData(label: 'B', value: 0),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbBarChart3D renders a populated chart', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbBarChart3D(
          maxValue: 10,
          data: [
            SbBarChart3DData(label: 'Food', value: 7),
            SbBarChart3DData(label: 'Travel', value: 3),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Food'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbRadarChart renders a polygon', (tester) async {
    await tester.pumpWidget(
      _host(
        SbRadarChart(
          data: const [
            SbRadarChartData(label: 'Food', value: 0.8),
            SbRadarChartData(label: 'Travel', value: 0.4),
            SbRadarChartData(label: 'Bills', value: 0.6),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbInteractivePieChart renders slices', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbInteractivePieChart(
          data: [
            SbPieChartData(value: 6, color: Colors.red, label: 'Food'),
            SbPieChartData(value: 4, color: Colors.blue, label: 'Travel'),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbTimelineVertical renders events', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbTimelineVertical(
          events: [
            SbTimelineEvent(time: '09:00', title: 'Scanned'),
            SbTimelineEvent(time: '10:00', title: 'Categorised'),
          ],
        ),
      ),
    );
    expect(find.text('Scanned'), findsOneWidget);
    expect(find.text('Categorised'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
