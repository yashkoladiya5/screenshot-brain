import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_carousel_slider.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

List<Widget> _items() => const [
  ColoredBox(color: Colors.red, child: Text('ONE')),
  ColoredBox(color: Colors.blue, child: Text('TWO')),
  ColoredBox(color: Colors.green, child: Text('THREE')),
];

/// Widget tests for the carousel slider: empty items, indicator semantics and
/// swipes, hidden indicators, autoplay clamping and negative heights.
void main() {
  testWidgets('empty items render an empty box', (tester) async {
    await tester.pumpWidget(_host(const SbCarouselSlider(items: [])));
    expect(find.byType(PageView), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows indicator semantics and updates on swipe', (tester) async {
    await tester.pumpWidget(_host(SbCarouselSlider(items: _items())));
    expect(find.text('ONE'), findsOneWidget);
    expect(find.bySemanticsLabel('Page 1 of 3'), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Page 2 of 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('indicators can be hidden', (tester) async {
    await tester.pumpWidget(
      _host(SbCarouselSlider(items: _items(), showIndicators: false)),
    );
    expect(find.bySemanticsLabel('Page 1 of 3'), findsNothing);
  });

  testWidgets('autoplay advances after the clamped minimum interval',
      (tester) async {
    await tester.pumpWidget(
      _host(
        SbCarouselSlider(
          items: _items(),
          autoPlay: true,
          autoPlayInterval: const Duration(milliseconds: 100),
        ),
      ),
    );
    // Interval clamps to 1s — nothing changes before that.
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.bySemanticsLabel('Page 1 of 3'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Page 2 of 3'), findsOneWidget);

    // Unmount and let any pending loop timer run out.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('tolerates a negative height', (tester) async {
    await tester.pumpWidget(
      _host(SbCarouselSlider(items: _items(), height: -10)),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
