import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_rotary_slider.dart';

void main() {
  testWidgets('SbAnimatedRotarySlider reports values through onChanged', (
    tester,
  ) async {
    double? value;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SbAnimatedRotarySlider(
              value: 50,
              onChanged: (v) => value = v,
            ),
          ),
        ),
      ),
    );
    expect(find.text('50'), findsOneWidget);

    // Drag across the ring: the widget must emit a new value.
    await tester.drag(find.byType(SbAnimatedRotarySlider), const Offset(60, 40));
    await tester.pump();
    expect(value, isNotNull);
  });

  testWidgets('SbAnimatedRotarySlider formats fractional values', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SbAnimatedRotarySlider(
              value: 0.5,
              min: 0,
              max: 1,
              onChanged: (_) {},
            ),
          ),
        ),
      ),
    );
    expect(find.text('0.5'), findsOneWidget);
  });

  testWidgets('SbAnimatedRotarySlider exposes slider semantics', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SbAnimatedRotarySlider(value: 25, onChanged: (_) {}),
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel(RegExp('Rotary slider')), findsOneWidget);
    semantics.dispose();
  });
}
