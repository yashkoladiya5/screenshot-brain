import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_color_picker.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

const _red = Color(0xFFFF0000);
const _green = Color(0xFF00FF00);
const _blue = Color(0xFF0000FF);

void main() {
  testWidgets('SbColorPicker renders every color', (tester) async {
    await tester.pumpWidget(
      _host(
        SbColorPicker(
          colors: const [_red, _green, _blue],
          selectedColor: _red,
          onColorSelected: (_) {},
        ),
      ),
    );
    expect(find.byType(SbColorPicker), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });

  testWidgets('SbColorPicker reports the selected color', (tester) async {
    Color? selected;
    await tester.pumpWidget(
      _host(
        SbColorPicker(
          colors: const [_red, _green, _blue],
          selectedColor: _red,
          onColorSelected: (color) => selected = color,
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Color #00FF00'));
    expect(selected, _green);
  });

  testWidgets('SbColorPicker labels colors and marks the current one', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbColorPicker(
          colors: const [_red, _green],
          selectedColor: _green,
          onColorSelected: (_) {},
        ),
      ),
    );
    final node = tester.getSemantics(find.bySemanticsLabel('Color #00FF00'));
    expect(node.flagsCollection.isSelected, Tristate.isTrue);
    expect(find.bySemanticsLabel('Color #FF0000'), findsOneWidget);
  });

  testWidgets('SbColorPicker handles an empty palette', (tester) async {
    await tester.pumpWidget(
      _host(
        SbColorPicker(
          colors: const [],
          selectedColor: _red,
          onColorSelected: (_) {},
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.check_rounded), findsNothing);
  });
}
