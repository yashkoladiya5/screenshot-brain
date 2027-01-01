import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_marquee.dart';
import 'package:screenshot_brain/core/components/sb_animated_wave_background.dart';
import 'package:screenshot_brain/core/components/sb_breathing_background.dart';
import 'package:screenshot_brain/core/components/sb_bubble_chart.dart';
import 'package:screenshot_brain/core/components/sb_carousel.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for background and chart widgets: breathing/wave backgrounds,
/// marquee, bubble chart and carousel with reduced motion.
void main() {
  testWidgets('SbBreathingBackground renders its child with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 200,
          height: 200,
          child: SbBreathingBackground(child: Text('BREATHE')),
        ),
        disableAnimations: true,
      ),
    );
    expect(find.text('BREATHE'), findsOneWidget);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbAnimatedWaveBackground renders its child with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 240,
          height: 200,
          child: SbAnimatedWaveBackground(
            waveColors: [Colors.blue, Colors.lightBlue],
            child: Text('WAVE'),
          ),
        ),
        disableAnimations: true,
      ),
    );
    expect(find.text('WAVE'), findsOneWidget);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbAnimatedMarquee renders text and disposes cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 160,
          child: SbAnimatedMarquee(text: 'Scrolling headline'),
        ),
      ),
    );
    expect(find.textContaining('Scrolling headline'), findsWidgets);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpWidget(_host(const SizedBox()));
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbBubbleChart renders bubbles and tolerates empty data', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 240,
          height: 240,
          child: SbBubbleChart(
            data: [
              SbBubbleData(x: 0.2, y: 0.4, size: 10, color: Colors.red),
              SbBubbleData(x: 0.8, y: 0.6, size: 14, color: Colors.blue),
            ],
          ),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 240,
          height: 240,
          child: SbBubbleChart(data: []),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbCarousel shows pages and advances via indicator', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 320,
          child: SbCarousel(
            items: const [
              ColoredBox(color: Colors.red, child: Text('ONE')),
              ColoredBox(color: Colors.blue, child: Text('TWO')),
            ],
          ),
        ),
      ),
    );
    expect(find.text('ONE'), findsOneWidget);
    await tester.fling(find.text('ONE'), const Offset(-280, 0), 1200);
    await tester.pumpAndSettle();
    expect(find.text('TWO'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
