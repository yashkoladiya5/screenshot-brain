import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_elastic_slider.dart';

/// Widget tests for the elastic slider: drag values, maximum clamping and
/// reduced-motion rubber band settling.
void main() {
  testWidgets('SbElasticSlider emits values while dragging', (tester) async {
    final values = <double>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              child: SbElasticSlider(
                value: 50,
                onChanged: values.add,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.drag(find.byType(SbElasticSlider), const Offset(80, 0));
    await tester.pump();
    expect(values, isNotEmpty);
    expect(values.last, greaterThan(50));
  });

  testWidgets('SbElasticSlider clamps at the maximum', (tester) async {
    final values = <double>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              child: SbElasticSlider(
                value: 100,
                onChanged: values.add,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.drag(find.byType(SbElasticSlider), const Offset(200, 0));
    await tester.pump();
    for (final value in values) {
      expect(value, lessThanOrEqualTo(100));
    }
  });

  testWidgets('SbElasticSlider settles the rubber band with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(400, 400),
          disableAnimations: true,
        ),
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 300,
                child: SbElasticSlider(value: 40, onChanged: (_) {}),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.drag(find.byType(SbElasticSlider), const Offset(40, -20));
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
