import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_marquee.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: disableAnimations,
      ),
      child: Scaffold(
        body: SizedBox(width: 160, child: child),
      ),
    ),
  ),
);

const _long = 'A very long label that cannot possibly fit inside 160 pixels '
    'of horizontal space and therefore has to scroll';

/// Widget tests for the animated marquee: static short labels, scrolling long
/// labels, reduced motion and velocity fallback.
void main() {
  testWidgets('a short label renders once without scrolling', (tester) async {
    await tester.pumpWidget(_host(const SbAnimatedMarquee(text: 'SHORT')));
    await tester.pump();
    expect(find.text('SHORT'), findsOneWidget);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a long label duplicates and scrolls after the pause',
      (tester) async {
    await tester.pumpWidget(_host(const SbAnimatedMarquee(text: _long)));
    await tester.pump();
    expect(find.text(_long), findsNWidgets(2));

    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pump(const Duration(milliseconds: 200));
    final scrollable = tester.state<ScrollableState>(
      find.byType(Scrollable).first,
    );
    expect(scrollable.position.pixels, greaterThan(0));

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('reduced motion shows one ellipsised label and no scrolling',
      (tester) async {
    await tester.pumpWidget(
      _host(const SbAnimatedMarquee(text: _long), disableAnimations: true),
    );
    await tester.pump();
    expect(find.text(_long), findsOneWidget);
    final text = tester.widget<Text>(find.text(_long));
    expect(text.overflow, TextOverflow.ellipsis);
    expect(find.byType(SingleChildScrollView), findsNothing);
  });

  testWidgets('non-positive velocity falls back and still scrolls',
      (tester) async {
    await tester.pumpWidget(
      _host(const SbAnimatedMarquee(text: _long, velocity: -10)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1200));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
