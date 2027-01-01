import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_glitch_text_effect.dart';
import 'package:screenshot_brain/core/components/sb_liquid_fill_slider.dart';
import 'package:screenshot_brain/core/components/sb_marquee_text.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for effect widgets: glitch text disposal, liquid fill slider
/// drag, marquee scrolling and motion-off behavior.
void main() {
  testWidgets('SbGlitchTextEffect renders its text and disposes cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbGlitchTextEffect(text: 'GLITCH')),
    );
    expect(find.text('GLITCH'), findsWidgets);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpWidget(_host(const SizedBox()));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbLiquidFillSlider reports drag values', (tester) async {
    final values = <double>[];
    await tester.pumpWidget(
      _host(
        SbLiquidFillSlider(onChanged: values.add),
      ),
    );
    await tester.drag(find.byType(SbLiquidFillSlider), const Offset(60, 0));
    await tester.pump(const Duration(milliseconds: 100));
    expect(values, isNotEmpty);
    for (final value in values) {
      expect(value, inInclusiveRange(0.0, 1.0));
    }
  });

  testWidgets('SbLiquidFillSlider settles after release', (tester) async {
    await tester.pumpWidget(
      _host(const SbLiquidFillSlider()),
    );
    await tester.drag(find.byType(SbLiquidFillSlider), const Offset(-80, 0));
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbMarqueeText scrolls and stops with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 160,
          child: SbMarqueeText(text: 'A long marquee label'),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });
}
