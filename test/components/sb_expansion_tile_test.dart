import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_expansion_tile.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('SbExpansionTile reports taps and expansion state', (
    tester,
  ) async {
    final changes = <bool>[];
    await tester.pumpWidget(
      _host(
        SbExpansionTile(
          title: 'Details',
          subtitle: 'More info',
          onExpansionChanged: changes.add,
          children: const [Text('Body')],
        ),
      ),
    );

    final node = tester.getSemantics(
      find.bySemanticsLabel('Details. More info'),
    );
    expect(node.flagsCollection.isExpanded, Tristate.isFalse);

    await tester.tap(find.text('Details'));
    await tester.pumpAndSettle();
    expect(changes, [true]);
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Details. More info'))
          .flagsCollection
          .isExpanded,
      Tristate.isTrue,
    );
  });

  testWidgets('SbExpansionTile reacts to a new initiallyExpanded', (
    tester,
  ) async {
    Widget build(bool expanded) => _host(
      SbExpansionTile(
        key: const ValueKey('tile'),
        title: 'Details',
        initiallyExpanded: expanded,
        children: const [Text('Body')],
      ),
    );

    await tester.pumpWidget(build(false));
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Details'))
          .flagsCollection
          .isExpanded,
      Tristate.isFalse,
    );

    await tester.pumpWidget(build(true));
    await tester.pumpAndSettle();
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Details'))
          .flagsCollection
          .isExpanded,
      Tristate.isTrue,
    );
  });
}
