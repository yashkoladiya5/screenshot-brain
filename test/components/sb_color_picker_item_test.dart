import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_color_picker_item.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbColorPickerItem renders a check only when selected', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbColorPickerItem(
          color: const Color(0xFFFF0000),
          isSelected: false,
          onTap: () {},
        ),
      ),
    );
    expect(find.byIcon(Icons.check_rounded), findsNothing);

    await tester.pumpWidget(
      _host(
        SbColorPickerItem(
          color: const Color(0xFFFF0000),
          isSelected: true,
          onTap: () {},
        ),
      ),
    );
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });

  testWidgets('SbColorPickerItem reports taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbColorPickerItem(
          color: const Color(0xFF00FF00),
          isSelected: false,
          onTap: () => taps++,
        ),
      ),
    );
    await tester.tap(find.byType(SbColorPickerItem));
    expect(taps, 1);
  });

  testWidgets('SbColorPickerItem labels its color for screen readers', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbColorPickerItem(
          color: const Color(0xFFFF0000),
          isSelected: false,
          onTap: () {},
        ),
      ),
    );
    expect(find.bySemanticsLabel('Color #FF0000'), findsOneWidget);
  });

  testWidgets('SbColorPickerItem announces selection state', (tester) async {
    await tester.pumpWidget(
      _host(
        SbColorPickerItem(
          color: const Color(0xFFFF0000),
          isSelected: true,
          onTap: () {},
        ),
      ),
    );
    final node = tester.getSemantics(find.byType(SbColorPickerItem));
    expect(node.flagsCollection.isSelected, Tristate.isTrue);
  });
}
