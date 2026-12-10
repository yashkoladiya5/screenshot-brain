import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_checkbox_list.dart';
import 'package:screenshot_brain/core/components/sb_animated_flip_digit.dart';
import 'package:screenshot_brain/core/components/sb_animated_hamburger.dart';
import 'package:screenshot_brain/core/components/sb_double_spring_tilt.dart';
import 'package:screenshot_brain/core/components/sb_spring_chain_slider.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets('SbDoubleSpringTilt stays flat with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbDoubleSpringTilt(child: SizedBox(width: 100, height: 100)),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbSpringChainSlider settles without ticking with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbSpringChainSlider(), disableAnimations: true),
    );
    await tester.drag(
      find.byType(SbSpringChainSlider),
      const Offset(40, 0),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbAnimatedHamburger snaps with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        SbAnimatedHamburger(isOpen: false, onPressed: () {}),
        disableAnimations: true,
      ),
    );
    await tester.pumpWidget(
      _host(
        SbAnimatedHamburger(isOpen: true, onPressed: () {}),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbAnimatedCheckboxList toggles instantly with motion off', (
    tester,
  ) async {
    final changes = <List<String>>[];
    await tester.pumpWidget(
      _host(
        SbAnimatedCheckboxList(
          items: const ['One', 'Two'],
          onChanged: changes.add,
        ),
        disableAnimations: true,
      ),
    );
    await tester.tap(find.text('One'));
    await tester.pumpAndSettle();
    expect(changes, [
      ['One'],
    ]);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbAnimatedFlipDigit jumps to its value with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedFlipDigit(initialValue: '1', newValue: '2'),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('2'), findsWidgets);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
