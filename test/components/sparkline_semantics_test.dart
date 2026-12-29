import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_sparkline.dart';

Widget _host(Widget child) =>
    MaterialApp(home: Scaffold(body: Center(child: child)));

void main() {
  testWidgets('SbSparkline announces its values with one decimal', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 200,
          height: 60,
          child: SbSparkline(data: const [1.0, 2.5, 4.0]),
        ),
      ),
    );
    expect(
      find.bySemanticsLabel('Sparkline. 1.0, 2.5, 4.0'),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('SbSparkline drops non-finite samples from the announcement', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 200,
          height: 60,
          child: SbSparkline(data: const [1.0, double.nan, 3.0]),
        ),
      ),
    );
    expect(
      find.bySemanticsLabel('Sparkline. 1.0, 3.0'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('SbSparkline renders nothing for empty data', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(SizedBox(width: 200, height: 60, child: SbSparkline(data: const []))),
    );
    expect(find.byType(SbSparkline), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Sparkline')), findsNothing);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('SbSparkline labels a single finite sample', (tester) async {
    // Fewer than two finite samples paints no line, but the summary still
    // announces the value.
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 200,
          height: 60,
          child: SbSparkline(data: const [5.0]),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Sparkline. 5.0'), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}