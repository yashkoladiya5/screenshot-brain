import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_chip.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbChip renders its label, icon and count', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbChip(label: 'Payments', icon: Icons.payments, count: 12),
      ),
    );
    expect(find.text('Payments'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.byIcon(Icons.payments), findsOneWidget);
  });

  testWidgets('SbChip reports taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(SbChip(label: 'Tap me', onTap: () => taps++)),
    );
    await tester.tap(find.byType(SbChip));
    expect(taps, 1);
  });

  testWidgets('SbChip exposes selection and tap semantics', (tester) async {
    await tester.pumpWidget(
      _host(
        SbChip(label: 'Selected', selected: true, count: 3, onTap: () {}),
      ),
    );
    expect(find.bySemanticsLabel('Selected, 3'), findsOneWidget);
  });

  testWidgets('SbChip shows a checkmark only when selected', (tester) async {
    await tester.pumpWidget(
      _host(const SbChip(label: 'Plain', showCheckWhenSelected: true)),
    );
    expect(find.byIcon(Icons.check_rounded), findsNothing);

    await tester.pumpWidget(
      _host(
        const SbChip(
          label: 'Checked',
          selected: true,
          showCheckWhenSelected: true,
        ),
      ),
    );
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });

  testWidgets('SbChipWrap hides itself when there are no chips', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbChipWrap(chips: [])),
    );
    expect(find.byType(Wrap), findsNothing);
  });

  testWidgets('SbChipWrap lays chips out in a wrap', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbChipWrap(
          chips: [SbChip(label: 'One'), SbChip(label: 'Two')],
        ),
      ),
    );
    expect(find.byType(Wrap), findsOneWidget);
    expect(find.text('One'), findsOneWidget);
    expect(find.text('Two'), findsOneWidget);
  });
}
