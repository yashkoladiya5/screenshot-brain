import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_liquid_pull_to_refresh.dart';

FixedScrollMetrics _metrics(double pixels) => FixedScrollMetrics(
  minScrollExtent: 0,
  maxScrollExtent: 1000,
  pixels: pixels,
  viewportDimension: 400,
  axisDirection: AxisDirection.down,
  devicePixelRatio: 1.0,
);

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: child),
  ),
);

void main() {
  testWidgets('SbLiquidPullToRefresh shows refresh state and recovers', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final completer = Completer<void>();
    var refreshCalls = 0;
    late BuildContext scrollContext;
    await tester.pumpWidget(
      _host(
        SbLiquidPullToRefresh(
          onRefresh: () {
            refreshCalls++;
            return completer.future;
          },
          child: Builder(
            builder: (context) {
              scrollContext = context;
              return const SizedBox.expand();
            },
          ),
        ),
        disableAnimations: true,
      ),
    );
    ScrollUpdateNotification(
      metrics: _metrics(-100),
      context: scrollContext,
      scrollDelta: -100,
    ).dispatch(scrollContext);
    await tester.pump();
    expect(find.bySemanticsLabel('Pull down to refresh'), findsOneWidget);
    expect(tester.takeException(), isNull);

    ScrollEndNotification(
      metrics: _metrics(-100),
      context: scrollContext,
    ).dispatch(scrollContext);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(refreshCalls, 1);
    expect(find.bySemanticsLabel('Refreshing'), findsOneWidget);

    completer.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Refreshing'), findsNothing);
    expect(tester.binding.hasScheduledFrame, isFalse);
    semantics.dispose();
  });

  testWidgets('SbLiquidPullToRefresh clears state when refresh throws', (
    tester,
  ) async {
    final errors = <Object>[];
    late BuildContext scrollContext;
    await runZonedGuarded(
      () async {
        await tester.pumpWidget(
          _host(
            SbLiquidPullToRefresh(
              onRefresh: () async => throw StateError('boom'),
              child: Builder(
                builder: (context) {
                  scrollContext = context;
                  return const SizedBox.expand();
                },
              ),
            ),
            disableAnimations: true,
          ),
        );
        ScrollUpdateNotification(
          metrics: _metrics(-100),
          context: scrollContext,
          scrollDelta: -100,
        ).dispatch(scrollContext);
        await tester.pump();
        ScrollEndNotification(
          metrics: _metrics(-100),
          context: scrollContext,
        ).dispatch(scrollContext);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel('Refreshing'), findsNothing);
      },
      (error, stack) => errors.add(error),
    );
    expect(errors, hasLength(1));
    expect(tester.takeException(), isNull);
  });
}
