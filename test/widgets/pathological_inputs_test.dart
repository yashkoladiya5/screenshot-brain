import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_3d_button.dart';
import 'package:screenshot_brain/core/components/sb_3d_card.dart';
import 'package:screenshot_brain/core/components/sb_3d_flip_card.dart';
import 'package:screenshot_brain/core/components/sb_animated_book_flip.dart';
import 'package:screenshot_brain/core/components/sb_animated_border.dart';
import 'package:screenshot_brain/core/components/sb_animated_counter_text.dart';
import 'package:screenshot_brain/core/components/sb_animated_flip_digit.dart';
import 'package:screenshot_brain/core/components/sb_animated_rating.dart';
import 'package:screenshot_brain/core/components/sb_animated_spotlight_card.dart';
import 'package:screenshot_brain/core/components/sb_animated_weather_card.dart';
import 'package:screenshot_brain/core/components/sb_bouncing_jelly_menu.dart';
import 'package:screenshot_brain/core/components/sb_bouncy_checkbox.dart';
import 'package:screenshot_brain/core/components/sb_color_picker.dart';
import 'package:screenshot_brain/core/components/sb_divider.dart';
import 'package:screenshot_brain/core/components/sb_elastic_toggle.dart';
import 'package:screenshot_brain/core/components/sb_floating_action_menu.dart';
import 'package:screenshot_brain/core/components/sb_flip_card.dart';
import 'package:screenshot_brain/core/components/sb_gooey_button.dart';
import 'package:screenshot_brain/core/components/sb_glitch_text.dart';
import 'package:screenshot_brain/core/components/sb_interactive_black_hole.dart';
import 'package:screenshot_brain/core/components/sb_interactive_fluid_mesh.dart';
import 'package:screenshot_brain/core/components/sb_interactive_magnetic_particles.dart';
import 'package:screenshot_brain/core/components/sb_interactive_card_stack.dart';
import 'package:screenshot_brain/core/components/sb_liquid_fill_button.dart';
import 'package:screenshot_brain/core/components/sb_like_button.dart';
import 'package:screenshot_brain/core/components/sb_magnetic_button.dart';
import 'package:screenshot_brain/core/components/sb_magnifying_glass.dart';
import 'package:screenshot_brain/core/components/sb_morphing_shape.dart';
import 'package:screenshot_brain/core/components/sb_neu_switch.dart';
import 'package:screenshot_brain/core/components/sb_notification_badge.dart';
import 'package:screenshot_brain/core/components/sb_password_strength.dart';
import 'package:screenshot_brain/core/components/sb_particle_explosion_button.dart';
import 'package:screenshot_brain/core/components/sb_plasma_globe_button.dart';
import 'package:screenshot_brain/core/components/sb_progress_button.dart';
import 'package:screenshot_brain/core/components/sb_rating.dart';
import 'package:screenshot_brain/core/components/sb_ripple_ring_button.dart';
import 'package:screenshot_brain/core/components/sb_shake_animation.dart';
import 'package:screenshot_brain/core/components/sb_signature_pad.dart';
import 'package:screenshot_brain/core/components/sb_split_flap_display.dart';
import 'package:screenshot_brain/core/components/sb_star_rating.dart';
import 'package:screenshot_brain/core/components/sb_staggered_list.dart';
import 'package:screenshot_brain/core/components/sb_stretchy_header.dart';
import 'package:screenshot_brain/core/components/sb_swipeable_deck.dart';
import 'package:screenshot_brain/core/components/sb_tilt_card.dart';
import 'package:screenshot_brain/core/components/sb_typing_indicator.dart';
import 'package:screenshot_brain/core/components/sb_water_ripple_effect.dart';

/// Regression suite for the sanitisation pass: every component below used to
/// assert (negative duration in AnimationController, negative size in
/// SizedBox/Icon/Container, NaN in a transform or padding) when a caller
/// computed its geometry or speed from data. Each test pumps the widget with
/// pathological inputs and fails if the framework caught an exception.
///
/// The components with perpetual `repeat()` animations are pumped for a few
/// frames instead of `pumpAndSettle`, which never settles on them.
Widget _wrap(Widget child) =>
    MaterialApp(home: Scaffold(body: Center(child: child)));

Future<void> _pumpFrames(WidgetTester tester, [int frames = 4]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  group('negative durations no longer assert', () {
    testWidgets('SbFlipCard', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const SbFlipCard(
            duration: Duration(milliseconds: -500),
            front: Text('front'),
            back: Text('back'),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Sb3DFlipCard', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const Sb3DFlipCard(
            duration: Duration(seconds: -1),
            front: Text('front'),
            back: Text('back'),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbLiquidFillButton', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SbLiquidFillButton(
            text: 'Hold',
            fillDuration: const Duration(milliseconds: -200),
            onFilled: () {},
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbAnimatedCounterText', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SbAnimatedCounterText(
            value: 42,
            duration: const Duration(milliseconds: -1),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbAnimatedFlipDigit', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const SbAnimatedFlipDigit(
            initialValue: '1',
            newValue: '2',
            duration: Duration(milliseconds: -10),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbAnimatedBorder', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SbAnimatedBorder(
            duration: const Duration(milliseconds: -30),
            child: const Text('bordered'),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbShakeAnimation', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SbShakeAnimation(
            shake: true,
            duration: const Duration(milliseconds: -40),
            child: const Text('shake'),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });
  });

  group('negative/NaN geometry no longer asserts', () {
    testWidgets('SbLikeButton size', (tester) async {
      await tester.pumpWidget(_wrap(const SbLikeButton(size: -10)));
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbNeuSwitch track', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SbNeuSwitch(
            value: false,
            onChanged: (_) {},
            width: -20,
            height: -10,
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbMagneticButton box', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SbMagneticButton(
            onPressed: () {},
            width: -30,
            height: -15,
            child: const Text('go'),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbTiltCard box', (tester) async {
      await tester.pumpWidget(
        _wrap(const SbTiltCard(width: -40, height: -20, child: Text('tilt'))),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbSignaturePad', (tester) async {
      await tester.pumpWidget(
        _wrap(const SbSignaturePad(height: -50, strokeWidth: -2)),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbMorphingShape', (tester) async {
      await tester.pumpWidget(_wrap(const SbMorphingShape(size: -60)));
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbElasticToggle track', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SbElasticToggle(
            value: false,
            onChanged: (_) {},
            width: -80,
            height: -40,
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbProgressButton height', (tester) async {
      await tester.pumpWidget(
        _wrap(SbProgressButton(onPressed: () async {}, height: -25)),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbRippleRingButton size', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SbRippleRingButton(
            onPressed: () {},
            size: -35,
            child: const Text('ripple'),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbBouncyCheckbox size', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SbBouncyCheckbox(value: false, onChanged: (_) {}, size: -12),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbParticleExplosionButton box', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SbParticleExplosionButton(
            onPressed: () {},
            width: -90,
            height: -30,
            child: const Text('boom'),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbTypingIndicator zero size', (tester) async {
      await tester.pumpWidget(_wrap(const SbTypingIndicator(size: 0)));
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbAnimatedRating icon size', (tester) async {
      await tester.pumpWidget(_wrap(const SbAnimatedRating(iconSize: -18)));
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbPlasmaGlobeButton size', (tester) async {
      await tester.pumpWidget(
        _wrap(SbPlasmaGlobeButton(onTap: () {}, size: -45)),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Sb3DCard tilt/radius/depth', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Sb3DCard(
            width: -100,
            height: -60,
            maxTiltAngle: double.nan,
            borderRadius: -8,
            depth: -6,
            child: const Text('card'),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbStaggeredList NaN slide offset', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SbStaggeredList(
            slideOffset: const Offset(double.nan, double.nan),
            children: const [Text('a'), Text('b')],
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbShakeAnimation NaN count/offset', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SbShakeAnimation(
            shake: true,
            shakeCount: double.nan,
            shakeOffset: double.infinity,
            child: const Text('shake'),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbColorPicker swatch geometry', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SbColorPicker(
            colors: const [Colors.red, Colors.blue],
            selectedColor: Colors.red,
            onColorSelected: (_) {},
            itemSize: -10,
            spacing: double.nan,
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbAnimatedWeatherCard box', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const SbAnimatedWeatherCard(
            weatherType: SbWeatherType.sunny,
            width: -20,
            height: double.nan,
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbStarRating star size', (tester) async {
      await tester.pumpWidget(
        _wrap(SbStarRating(rating: 3.0, starSize: -8)),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbStretchyHeader NaN expanded height', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SbStretchyHeader(
            expandedHeight: double.nan,
            header: Container(height: 100, color: Colors.blue),
            body: const Text('body'),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbGooeyButton canvas size', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SbGooeyButton(
            onPressed: () {},
            width: -10,
            height: double.nan,
            child: const Text('goo'),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbAnimatedSpotlightCard canvas size', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const SbAnimatedSpotlightCard(
            width: -20,
            height: double.nan,
            child: Text('spotlight'),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbSplitFlapDisplay NaN geometry', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const SbSplitFlapDisplay(
            text: 'AB',
            widthPerChar: double.nan,
            height: -15,
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbRating invalid icon size', (tester) async {
      // maxRating stays >= rating so the constructor assert passes; the
      // icon size is the unsanitized input (Icon asserts on negatives).
      await tester.pumpWidget(
        _wrap(const SbRating(rating: 0, maxRating: 0, iconSize: -10)),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        _wrap(const SbRating(rating: 2.5, maxRating: 5, iconSize: double.nan)),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbNotificationBadge NaN offset', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SbNotificationBadge(
            count: 3,
            offset: const Offset(double.nan, double.nan),
            child: const Icon(Icons.notifications),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbInteractiveBlackHole negative particle count', (tester) async {
      await tester.pumpWidget(
        _wrap(const SbInteractiveBlackHole(particleCount: -5)),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbFloatingActionMenu empty items', (tester) async {
      await tester.pumpWidget(
        _wrap(const SbFloatingActionMenu(items: [])),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Sb3dButton negative box', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Sb3dButton(
            onPressed: () {},
            color: Colors.blue,
            shadowColor: Colors.black,
            width: -10,
            height: -5,
            depth: -2,
            child: const Text('go'),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbPasswordStrengthMeter negative width', (tester) async {
      await tester.pumpWidget(
        _wrap(const SbPasswordStrengthMeter(password: 'abc', width: -10)),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbMagnifyingGlass negative radius and border', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const SbMagnifyingGlass(
            radius: -10,
            borderWidth: -1,
            child: Text('lens'),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbAnimatedBookFlip negative cover', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SbAnimatedBookFlip(
            pages: const [Text('a'), Text('b')],
            width: -10,
            height: -5,
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Sb3DFlipCard negative box', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const Sb3DFlipCard(
            width: -10,
            height: -5,
            front: Text('front'),
            back: Text('back'),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbDivider negative geometry', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const SbDivider(height: -5, thickness: -1, indent: -2),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbInteractiveCardStack negative card size', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SbInteractiveCardStack(
            cards: const [Card(child: Text('a')), Card(child: Text('b'))],
            cardWidth: -5,
            cardHeight: -5,
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbSwipeableDeck negative card size', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SbSwipeableDeck(
            cards: const [Card(child: Text('a')), Card(child: Text('b'))],
            cardWidth: -5,
            cardHeight: -5,
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbInteractiveFluidMesh degenerate grid dimensions',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          const SizedBox(
            width: 200,
            height: 200,
            child: SbInteractiveFluidMesh(columns: 1, rows: 0),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbInteractiveMagneticParticles negative count',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          const SizedBox(
            width: 200,
            height: 200,
            child: SbInteractiveMagneticParticles(count: -5),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbRippleRingButton negative ripple count', (tester) async {
      await tester.pumpWidget(
        _wrap(
          SbRippleRingButton(
            onPressed: () {},
            rippleCount: -3,
            child: const Text('ripple'),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbBouncingJellyMenu selection fires and stays quiet',
        (tester) async {
      var selected = -1;
      await tester.pumpWidget(
        _wrap(
          SbBouncingJellyMenu(
            icons: const [Icons.home, Icons.search],
            onItemSelected: (index) => selected = index,
          ),
        ),
      );
      await tester.tap(find.byIcon(Icons.search));
      await tester.pump();
      expect(selected, 1);
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbWaterRippleEffect ripple budget clamps', (tester) async {
      // A pathological budget used to create a controller per tap and never
      // evict any; the clamp keeps the pool bounded.
      await tester.pumpWidget(
        _wrap(
          SizedBox(
            width: 200,
            height: 200,
            child: SbWaterRippleEffect(
              maxRipples: 1000,
              child: const ColoredBox(color: Colors.blue),
            ),
          ),
        ),
      );
      for (var i = 0; i < 60; i++) {
        await tester.tapAt(const Offset(100, 100));
        await tester.pump(const Duration(milliseconds: 30));
      }
      expect(tester.takeException(), isNull);

      // A zero budget must not create ripples at all.
      await tester.pumpWidget(
        _wrap(
          SizedBox(
            width: 200,
            height: 200,
            child: SbWaterRippleEffect(
              maxRipples: 0,
              child: const ColoredBox(color: Colors.blue),
            ),
          ),
        ),
      );
      await tester.tapAt(const Offset(100, 100));
      await _pumpFrames(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SbGlitchText stops cleanly when animation is disabled',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          const SbGlitchText(
            text: 'GLITCH',
            isAnimated: true,
            glitchInterval: Duration(milliseconds: 50),
          ),
        ),
      );
      // Let at least one burst fire, then disable animation mid-flight:
      // the stop path must reset the glitch state via whenCompleteOrCancel.
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpWidget(
        _wrap(
          const SbGlitchText(
            text: 'GLITCH',
            isAnimated: false,
            glitchInterval: Duration(milliseconds: 50),
          ),
        ),
      );
      await _pumpFrames(tester);
      expect(find.text('GLITCH'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });
}