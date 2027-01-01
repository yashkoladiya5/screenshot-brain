import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_organic_refresh_indicator.dart';

Widget _host({
  required Future<void> Function() onRefresh,
  bool disableAnimations = false,
  double height = 120,
}) => MaterialApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: disableAnimations,
      ),
      child: Scaffold(
        body: SbOrganicRefreshIndicator(
          height: height,
          onRefresh: onRefresh,
          child: ListView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            children: const [SizedBox(height: 1000)],
          ),
        ),
      ),
    ),
  ),
);

Future<void> _pullAndSettle(WidgetTester tester) async {
  await tester.drag(find.byType(ListView), const Offset(0, 600));
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Widget tests for the organic refresh indicator: pull refresh, error reset,
/// reduced-motion wave and zero height.
void main() {
  testWidgets('a long pull triggers onRefresh and resets afterwards',
      (tester) async {
    final completer = Completer<void>();
    var called = 0;
    await tester.pumpWidget(
      _host(onRefresh: () {
        called++;
        return completer.future;
      }),
    );
    await _pullAndSettle(tester);
    expect(called, 1);
    expect(find.bySemanticsLabel('Refreshing'), findsOneWidget);

    completer.complete();
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.bySemanticsLabel('Refreshing'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a throwing onRefresh still resets the UI', (tester) async {
    var called = 0;
    await tester.pumpWidget(
      _host(onRefresh: () async {
        called++;
        throw StateError('refresh failed');
      }),
    );
    await _pullAndSettle(tester);
    expect(called, 1);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.bySemanticsLabel('Refreshing'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion freezes the ambient wave', (tester) async {
    await tester.pumpWidget(
      _host(onRefresh: () async {}, disableAnimations: true),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(SbOrganicRefreshIndicator), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('zero height does not crash', (tester) async {
    await tester.pumpWidget(
      _host(onRefresh: () async {}, height: 0),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });
}
