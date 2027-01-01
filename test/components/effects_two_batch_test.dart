import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_rating_bar.dart';
import 'package:screenshot_brain/core/components/sb_ripple_background.dart';
import 'package:screenshot_brain/core/components/sb_rotating_border.dart';
import 'package:screenshot_brain/core/components/sb_scratch_card.dart';
import 'package:screenshot_brain/core/components/sb_section_header.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(
      body: Center(
        child: SizedBox(width: 320, child: SingleChildScrollView(child: child)),
      ),
    ),
  ),
);

/// Widget tests for rating bar, ripple/rotating backgrounds, scratch card and
/// section header action.
void main() {
  testWidgets('SbRatingBar taps update the rating', (tester) async {
    final values = <int>[];
    await tester.pumpWidget(
      _host(
        SbRatingBar(rating: 2, onRatingChanged: values.add),
      ),
    );
    // Tap the 5th star directly; tapping the widget centre can land
    // between the small hit areas.
    await tester.tap(find.byIcon(Icons.star_outline_rounded).at(2));
    await tester.pump();
    expect(values, isNotEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbRippleBackground renders its child with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 240,
          height: 240,
          child: SbRippleBackground(child: const Text('RIPPLE')),
        ),
        disableAnimations: true,
      ),
    );
    expect(find.text('RIPPLE'), findsOneWidget);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbRotatingBorder renders its child with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 160,
          height: 80,
          child: SbRotatingBorder(child: Center(child: Text('ROTATE'))),
        ),
        disableAnimations: true,
      ),
    );
    expect(find.text('ROTATE'), findsOneWidget);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbScratchCard renders cover and prize, scratches safely', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 240,
          height: 140,
          child: SbScratchCard(
            cover: const ColoredBox(color: Colors.grey),
            scratchThreshold: 0.1,
            onScratchCompleted: () {},
            child: const Center(child: Text('PRIZE')),
          ),
        ),
      ),
    );
    expect(find.text('PRIZE'), findsOneWidget);
    await tester.drag(find.byType(SbScratchCard), const Offset(60, 20));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbSectionHeader fires its action', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbSectionHeader(
          title: 'Recent',
          subtitle: 'Last 7 days',
          actionLabel: 'See all',
          onAction: () => taps++,
        ),
      ),
    );
    expect(find.text('Recent'), findsOneWidget);
    await tester.tap(find.text('See all'));
    expect(taps, 1);
  });
}
