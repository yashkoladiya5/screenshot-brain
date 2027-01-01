import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_confetti_overlay.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: disableAnimations),
    child: Scaffold(body: child),
  ),
);

Widget _overlay({bool playing = true, int count = 10, List<Color>? colors}) =>
    SbConfettiOverlay(
      isPlaying: playing,
      count: count,
      colors: colors,
      child: const SizedBox.expand(child: ColoredBox(color: Colors.black)),
    );

Finder _painter(WidgetTester tester) => find.descendant(
  of: find.byType(SbConfettiOverlay),
  matching: find.byType(CustomPaint),
);

/// Widget tests for the confetti overlay: play/stop visibility, reduced
/// motion, playback toggling and degenerate color/count inputs.
void main() {
  testWidgets('paints while playing and hides once stopped', (tester) async {
    await tester.pumpWidget(_host(_overlay(playing: true)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_painter(tester), findsOneWidget);

    await tester.pumpWidget(_host(_overlay(playing: false)));
    await tester.pump();
    expect(_painter(tester), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('stays hidden when reduced motion is on', (tester) async {
    await tester.pumpWidget(
      _host(_overlay(playing: true), disableAnimations: true),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(_painter(tester), findsNothing);
  });

  testWidgets('toggles on when isPlaying switches from false to true',
      (tester) async {
    await tester.pumpWidget(_host(_overlay(playing: false)));
    await tester.pump();
    expect(_painter(tester), findsNothing);

    await tester.pumpWidget(_host(_overlay(playing: true)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_painter(tester), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tolerates an empty color list and zero/negative count',
      (tester) async {
    await tester.pumpWidget(
      _host(_overlay(playing: true, count: -5, colors: const [])),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 4));
    expect(tester.takeException(), isNull);
  });
}
