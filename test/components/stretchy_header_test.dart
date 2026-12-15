import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_stretchy_header.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: child),
);

void main() {
  testWidgets('SbAnimatedStretchyHeader keeps the body scrollable', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedStretchyHeader(
          expandedHeight: 220,
          collapsedHeight: 80,
          header: ColoredBox(color: Colors.blue),
          body: SizedBox(height: 1200, child: Text('BODY CONTENT')),
        ),
      ),
    );
    expect(find.text('BODY CONTENT'), findsOneWidget);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbAnimatedStretchyHeader clamps collapsed above expanded', (
    tester,
  ) async {
    // collapsedHeight larger than expandedHeight used to produce reversed
    // clamp bounds and throw during build.
    await tester.pumpWidget(
      _host(
        const SbAnimatedStretchyHeader(
          expandedHeight: 100,
          collapsedHeight: 400,
          header: ColoredBox(color: Colors.blue),
          body: SizedBox(height: 600),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbAnimatedStretchyHeader handles a zero expanded height', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedStretchyHeader(
          expandedHeight: 0,
          collapsedHeight: 0,
          header: ColoredBox(color: Colors.blue),
          body: SizedBox(height: 600),
        ),
      ),
    );
    // Pull down to stretch: the scale math must not divide by zero.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 120));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
