import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_confetti.dart';
import 'package:screenshot_brain/core/components/sb_confetti_button.dart';
import 'package:screenshot_brain/core/components/sb_floating_music_player.dart';
import 'package:screenshot_brain/core/components/sb_fractal_tree_generator.dart';
import 'package:screenshot_brain/core/components/sb_frosted_glass_card.dart';
import 'package:screenshot_brain/core/components/sb_interactive_viewer_overlay.dart';
import 'package:screenshot_brain/core/components/sb_particle_text.dart';
import 'package:screenshot_brain/core/components/sb_timeline.dart';

/// Coverage suite for the component families that had no tests at all
/// (found by diffing lib/core/components against test/). Two of these
/// widgets carry fixes from the sanitisation pass that are only safe
/// because of tests here:
///
/// * [SbFractalTreeGenerator] drives two AnimationControllers through one
///   `vsync: this` — the old SingleTickerProviderStateMixin asserted on the
///   second createTicker call, i.e. on the first flick.
/// * [SbFrostedGlassCard] takes a zero-sigma fast path that skips the
///   backdrop save layer; a negative blur must not assert either.
Widget _host(Widget child) =>
    MaterialApp(home: Scaffold(body: Center(child: child)));

Future<void> _pumpFrames(WidgetTester tester, [int frames = 4]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  group('previously untested components', () {
    testWidgets('SbFractalTreeGenerator grows and survives a flick',
        (tester) async {
      await tester.pumpWidget(
        _host(
          const SizedBox(
            width: 300,
            height: 300,
            child: SbFractalTreeGenerator(),
          ),
        ),
      );
      await _pumpFrames(tester);
      // The flick creates the wind spring — the second vsync consumer that
      // used to assert.
      await tester.drag(
        find.byType(SbFractalTreeGenerator),
        const Offset(40, 0),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbFractalTreeGenerator negative depth does not recurse',
        (tester) async {
      await tester.pumpWidget(
        _host(
          const SizedBox(
            width: 200,
            height: 200,
            child: SbFractalTreeGenerator(maxDepth: -3),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbFrostedGlassCard zero and negative blur render',
        (tester) async {
      await tester.pumpWidget(
        _host(
          const SizedBox(
            width: 200,
            height: 120,
            child: SbFrostedGlassCard(
              blur: 0,
              child: Text('glass'),
            ),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        _host(
          const SizedBox(
            width: 200,
            height: 120,
            child: SbFrostedGlassCard(
              blur: -5,
              child: Text('glass'),
            ),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbFloatingMusicPlayer controls fire their callbacks',
        (tester) async {
      var toggles = 0;
      var nexts = 0;
      var prevs = 0;
      await tester.pumpWidget(
        _host(
          SizedBox(
            width: 360,
            child: SbFloatingMusicPlayer(
              title: 'Track',
              artist: 'Artist',
              imageUrl: 'https://example.com/art.png',
              onPlayPauseToggle: () => toggles++,
              onNext: () => nexts++,
              onPrevious: () => prevs++,
            ),
          ),
        ),
      );
      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await tester.pump();
      expect(toggles, 1);

      await tester.tap(find.byIcon(Icons.skip_next_rounded));
      await tester.tap(find.byIcon(Icons.skip_previous_rounded));
      await tester.pump();
      expect(nexts, 1);
      expect(prevs, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbConfetti plays and stops without exceptions',
        (tester) async {
      final controller = SbConfettiController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _host(SbConfetti(controller: controller)),
      );
      controller.play();
      await _pumpFrames(tester);
      controller.stop();
      await _pumpFrames(tester, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbConfettiButton fires onPressed', (tester) async {
      var pressed = 0;
      await tester.pumpWidget(
        _host(
          SizedBox(
            width: 200,
            child: SbConfettiButton(
              onPressed: () => pressed++,
              child: const Text('celebrate'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('celebrate'));
      await tester.pump();
      expect(pressed, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbParticleText renders and tolerates bad geometry',
        (tester) async {
      await tester.pumpWidget(_host(const SbParticleText(text: 'HELLO')));
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        _host(
          const SbParticleText(
            text: 'HELLO',
            particleDensity: -1,
            width: -10,
            height: -5,
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbTimeline renders its items', (tester) async {
      await tester.pumpWidget(
        _host(
          const SizedBox(
            height: 300,
            child: SbTimeline(
              items: [
                SbTimelineItem(title: 'First', time: '09:00'),
                SbTimelineItem(
                  title: 'Second',
                  description: 'done',
                  isCompleted: true,
                  isLast: true,
                ),
              ],
            ),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(find.text('First'), findsOneWidget);
      expect(find.text('Second'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbInteractiveViewerOverlay wraps its child', (tester) async {
      await tester.pumpWidget(
        _host(
          const SizedBox(
            width: 200,
            height: 200,
            child: SbInteractiveViewerOverlay(
              child: Icon(Icons.image),
            ),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(find.byIcon(Icons.image), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}