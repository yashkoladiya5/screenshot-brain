import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_slider_alt.dart';
import 'package:screenshot_brain/core/components/sb_sparkline.dart';
import 'package:screenshot_brain/core/components/sb_stat_card.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(
      body: Center(
        child: SizedBox(width: 320, child: SingleChildScrollView(child: child)),
      ),
    ),
  ),
);

void main() {
  testWidgets('SbSliderAlt emits values while dragging', (tester) async {
    final values = <double>[];
    await tester.pumpWidget(
      _host(
        SbSliderAlt(
          value: 0.5,
          onChanged: values.add,
        ),
      ),
    );
    await tester.drag(find.byType(SbSliderAlt), const Offset(80, 0));
    await tester.pump();
    expect(values, isNotEmpty);
    for (final value in values) {
      expect(value, inInclusiveRange(0.0, 1.0));
    }
  });

  testWidgets('SbSliderAlt clamps to its max', (tester) async {
    final values = <double>[];
    await tester.pumpWidget(
      _host(
        SbSliderAlt(
          value: 1.0,
          onChanged: values.add,
        ),
      ),
    );
    await tester.drag(find.byType(SbSliderAlt), const Offset(200, 0));
    await tester.pump();
    for (final value in values) {
      expect(value, lessThanOrEqualTo(1.0));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbSparkline renders data points and empty data', (tester) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 200,
          height: 60,
          child: SbSparkline(data: const [3, 7, 2, 9, 4]),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 200,
          height: 60,
          child: SbSparkline(data: const []),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbStatCard shows its stats and forwards taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbStatCard(
          icon: Icons.receipt,
          label: 'This month',
          value: '₹4,320',
          caption: '12 receipts',
          onTap: () => taps++,
        ),
      ),
    );
    expect(find.text('This month'), findsOneWidget);
    expect(find.text('₹4,320'), findsOneWidget);
    expect(find.text('12 receipts'), findsOneWidget);
    await tester.tap(find.text('This month'));
    expect(taps, 1);
  });
}
