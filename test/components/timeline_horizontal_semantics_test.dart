import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_timeline_horizontal.dart';

Widget _host(Widget child) =>
    MaterialApp(home: Scaffold(body: Center(child: child)));

void main() {
  testWidgets('SbTimelineHorizontal announces each step state', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        SbTimelineHorizontal(
          steps: const ['Start', 'Scan', 'Done'],
          currentStep: 1,
        ),
      ),
    );
    expect(
      find.bySemanticsLabel('Start, step 1 of 3, completed'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Scan, step 2 of 3, current'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Done, step 3 of 3, upcoming'),
      findsOneWidget,
    );
    semantics.dispose();
  });

  test('SbTimelineHorizontal rejects an empty step list', () {
    expect(
      () => SbTimelineHorizontal(steps: const [], currentStep: 0),
      throwsAssertionError,
    );
  });

  test('SbTimelineHorizontal rejects an out-of-range current step', () {
    expect(
      () => SbTimelineHorizontal(
        steps: const ['Start', 'Scan'],
        currentStep: 99,
      ),
      throwsAssertionError,
    );
    expect(
      () => SbTimelineHorizontal(
        steps: const ['Start', 'Scan'],
        currentStep: -5,
      ),
      throwsAssertionError,
    );
  });
}