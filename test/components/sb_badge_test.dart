import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_badge.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbBadge renders its label', (tester) async {
    await tester.pumpWidget(_host(const SbBadge(label: 'Processed')));
    expect(find.text('Processed'), findsOneWidget);
  });

  testWidgets('SbBadge renders an optional leading icon', (tester) async {
    await tester.pumpWidget(
      _host(const SbBadge(label: 'Done', icon: Icons.check)),
    );
    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets('SbBadge soft variant still shows the label', (tester) async {
    await tester.pumpWidget(
      _host(const SbBadge(label: 'Muted', soft: true)),
    );
    expect(find.text('Muted'), findsOneWidget);
  });

  testWidgets('SbBadge ellipsizes long labels on one line', (tester) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 80,
          child: SbBadge(label: 'A very long status label that cannot fit'),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(
      find.text('A very long status label that cannot fit'),
      findsOneWidget,
    );
  });
}
