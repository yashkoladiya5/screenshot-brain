import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_statistic.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbStatistic renders label, prefix, value and suffix', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbStatistic(
          label: 'Revenue',
          prefix: '₹',
          value: '1,200',
          suffix: '/mo',
        ),
      ),
    );
    expect(find.text('Revenue'), findsOneWidget);
    expect(find.text('₹'), findsOneWidget);
    expect(find.text('1,200'), findsOneWidget);
    expect(find.text('/mo'), findsOneWidget);
  });

  testWidgets('SbStatistic exposes prefix and suffix to semantics', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbStatistic(
          label: 'Revenue',
          prefix: '₹',
          value: '1,200',
        ),
      ),
    );
    expect(find.bySemanticsLabel('Revenue: ₹1,200'), findsOneWidget);
  });

  testWidgets('SbStatistic announces an upward trend', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbStatistic(
          label: 'Revenue',
          value: '1,200',
          trendValue: '12%',
        ),
      ),
    );
    expect(
      find.bySemanticsLabel('Revenue: 1,200. up 12%'),
      findsOneWidget,
    );
  });

  testWidgets('SbStatistic announces a downward trend', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbStatistic(
          label: 'Spend',
          value: '800',
          isPositiveTrend: false,
          trendValue: '5%',
        ),
      ),
    );
    expect(
      find.bySemanticsLabel('Spend: 800. down 5%'),
      findsOneWidget,
    );
  });

  testWidgets('SbStatistic renders an icon when supplied', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbStatistic(
          label: 'Screenshots',
          value: '42',
          icon: Icons.photo_library,
        ),
      ),
    );
    expect(find.byIcon(Icons.photo_library), findsOneWidget);
  });
}
