import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_bar_chart_3d.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: disableAnimations,
      ),
      child: Scaffold(body: Center(child: child)),
    ),
  ),
);

const _data = [
  SbBarChart3DData(label: 'Jan', value: 30),
  SbBarChart3DData(label: 'Feb', value: 80),
];

/// Widget tests for the 3D bar chart: value labels, semantics, empty data,
/// over-max clamping and reduced-motion snapping.
void main() {
  testWidgets('renders value labels and the semantic summary', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(const SbBarChart3D(data: _data, maxValue: 100)),
    );
    await tester.pumpAndSettle();
    expect(find.text('30'), findsOneWidget);
    expect(find.text('80'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'Bar chart\. Jan 30, Feb 80')),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('empty data renders without bars', (tester) async {
    await tester.pumpWidget(
      _host(const SbBarChart3D(data: [], maxValue: 100)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SbBarChart3D), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('clamps over-max values and tolerates bad geometry',
      (tester) async {
    await tester.pumpWidget(
      _host(
        const SbBarChart3D(
          data: [
            SbBarChart3DData(label: 'Big', value: 250),
            SbBarChart3DData(label: 'Bad', value: double.nan),
          ],
          maxValue: 100,
          height: double.nan,
          barWidth: -10,
          depth: -5,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('250'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion snaps the bars in without animating',
      (tester) async {
    await tester.pumpWidget(
      _host(
        const SbBarChart3D(data: _data, maxValue: 100),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(find.text('30'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
