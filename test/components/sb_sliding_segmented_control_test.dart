import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_sliding_segmented_control.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbSlidingSegmentedControl renders every segment', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbSlidingSegmentedControl(
          segments: const ['Day', 'Week', 'Month'],
          onValueChanged: (_) {},
        ),
      ),
    );
    expect(find.text('Day'), findsOneWidget);
    expect(find.text('Week'), findsOneWidget);
    expect(find.text('Month'), findsOneWidget);
  });

  testWidgets('SbSlidingSegmentedControl reports a changed segment', (
    tester,
  ) async {
    int? changed;
    await tester.pumpWidget(
      _host(
        SbSlidingSegmentedControl(
          segments: const ['Day', 'Week'],
          onValueChanged: (index) => changed = index,
        ),
      ),
    );
    await tester.tap(find.text('Week'));
    expect(changed, 1);
  });

  testWidgets('SbSlidingSegmentedControl ignores tapping the current segment', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(
        SbSlidingSegmentedControl(
          segments: const ['Day', 'Week'],
          onValueChanged: (_) => calls++,
        ),
      ),
    );
    await tester.tap(find.text('Day'));
    expect(calls, 0);
  });

  testWidgets('SbSlidingSegmentedControl marks the active segment', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbSlidingSegmentedControl(
          segments: const ['Day', 'Week'],
          initialIndex: 1,
          onValueChanged: (_) {},
        ),
      ),
    );
    final node = tester.getSemantics(find.bySemanticsLabel('Week'));
    expect(node.hasFlag(SemanticsFlag.isSelected), isTrue);
  });

  testWidgets('SbSlidingSegmentedControl stays still with reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(400, 400),
            disableAnimations: true,
          ),
          child: Scaffold(
            body: Center(
              child: SbSlidingSegmentedControl(
                segments: const ['Day', 'Week'],
                onValueChanged: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Week'));
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
