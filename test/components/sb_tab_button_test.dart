import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_tab_button.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbTabButton reports taps and its selected state', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(SbTabButton(label: 'Bills', isSelected: true, onTap: () => taps++)),
    );
    await tester.tap(find.text('Bills'));
    expect(taps, 1);
    final node = tester.getSemantics(find.byType(SbTabButton));
    expect(node.flagsCollection.isSelected, Tristate.isTrue);
  });

  testWidgets('SbTabButton ignores taps when disabled', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbTabButton(
          label: 'Bills',
          isSelected: false,
          enabled: false,
          onTap: () => taps++,
        ),
      ),
    );
    await tester.tap(find.text('Bills'));
    expect(taps, 0);
  });

  testWidgets('SbTabButton exposes a custom semantic label', (tester) async {
    await tester.pumpWidget(
      _host(
        SbTabButton(
          label: 'UPI',
          semanticLabel: 'UPI receipts',
          isSelected: false,
          onTap: () {},
        ),
      ),
    );
    expect(find.bySemanticsLabel('UPI receipts'), findsOneWidget);
  });

  testWidgets('SbTabButton supports a long-press action', (tester) async {
    var longPresses = 0;
    await tester.pumpWidget(
      _host(
        SbTabButton(
          label: 'Bills',
          isSelected: false,
          onTap: () {},
          onLongPress: () => longPresses++,
        ),
      ),
    );
    await tester.longPress(find.text('Bills'));
    expect(longPresses, 1);
  });
}
