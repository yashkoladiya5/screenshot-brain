import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_folding_ticket.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 500),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

Widget _ticket() => const SbFoldingTicket(
  width: 240,
  height: 300,
  topHalf: Text('top cover'),
  bottomHalf: Text('bottom cover'),
  innerTop: Text('inner top'),
  innerBottom: Text('inner bottom'),
);

void main() {
  testWidgets('SbFoldingTicket toggles and announces expanded state', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_host(_ticket(), disableAnimations: true));
    expect(find.bySemanticsLabel('Folding ticket'), findsOneWidget);
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Folding ticket'))
          .flagsCollection
          .isExpanded,
      Tristate.isFalse,
    );
    await tester.tap(find.byType(SbFoldingTicket));
    await tester.pump();
    expect(
      tester
          .getSemantics(find.bySemanticsLabel('Folding ticket'))
          .flagsCollection
          .isExpanded,
      Tristate.isTrue,
    );
    expect(tester.binding.hasScheduledFrame, isFalse);
    semantics.dispose();
  });

  testWidgets('SbFoldingTicket folds bottom cover past halfway when open', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_ticket()));
    await tester.tap(find.byType(SbFoldingTicket));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('bottom cover'), findsNothing);
    expect(find.text('inner bottom'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('SbFoldingTicket sanitizes non-finite dimensions', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbFoldingTicket(
          width: double.nan,
          height: double.nan,
          topHalf: SizedBox(),
          bottomHalf: SizedBox(),
          innerTop: SizedBox(),
          innerBottom: SizedBox(),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(SbFoldingTicket)), const Size(0, 0));
  });
}
