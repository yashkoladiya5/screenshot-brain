import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_liquid_refresh.dart';

Widget _host({
  required Future<void> Function() onRefresh,
  Key? listKey,
}) => MaterialApp(
  home: Scaffold(
    body: SbAnimatedLiquidRefresh(
      onRefresh: onRefresh,
      child: ListView(
        key: listKey,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        children: const [SizedBox(height: 1000)],
      ),
    ),
  ),
);

/// Widget tests for the liquid refresh indicator: threshold-triggered refresh,
/// error recovery and short-pull ignore.
void main() {
  testWidgets('pulling past the threshold runs onRefresh and shows a spinner',
      (tester) async {
    final completer = Completer<void>();
    var called = 0;
    await tester.pumpWidget(
      _host(onRefresh: () {
        called++;
        return completer.future;
      }),
    );

    await tester.drag(find.byType(ListView), const Offset(0, 600));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(called, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.complete();
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('recovers when onRefresh throws', (tester) async {
    var called = 0;
    await tester.pumpWidget(
      _host(onRefresh: () async {
        called++;
        throw StateError('refresh failed');
      }),
    );

    await tester.drag(find.byType(ListView), const Offset(0, 600));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(called, 1);
    // The finally block must clear the spinner even on failure.
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a short pull does not trigger onRefresh', (tester) async {
    var called = 0;
    await tester.pumpWidget(
      _host(onRefresh: () async {
        called++;
      }),
    );
    await tester.drag(find.byType(ListView), const Offset(0, 40));
    await tester.pumpAndSettle();
    expect(called, 0);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
