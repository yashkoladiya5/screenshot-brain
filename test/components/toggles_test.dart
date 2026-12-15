import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_elastic_toggle.dart';
import 'package:screenshot_brain/core/components/sb_segmented_control.dart';
import 'package:screenshot_brain/core/components/sb_sliding_segmented_control.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets('SbElasticToggle toggles on tap and drag', (tester) async {
    var value = false;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => _host(
          SbElasticToggle(
            value: value,
            onChanged: (next) => setState(() => value = next),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(SbElasticToggle));
    await tester.pumpAndSettle();
    expect(value, isTrue);

    await tester.drag(find.byType(SbElasticToggle), const Offset(-40, 0));
    await tester.pumpAndSettle();
    expect(value, isFalse);
  });

  testWidgets('SbElasticToggle ignores input when disabled', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(
        SbElasticToggle(
          value: false,
          enabled: false,
          onChanged: (_) => calls++,
        ),
      ),
    );
    await tester.tap(find.byType(SbElasticToggle));
    await tester.pumpAndSettle();
    expect(calls, 0);
  });

  testWidgets('SbElasticToggle is announced as a switch', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        SbElasticToggle(
          value: true,
          semanticLabel: 'Notifications',
          onChanged: (_) {},
        ),
      ),
    );
    expect(
      find.bySemanticsLabel(RegExp('Notifications')),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('SbSegmentedControl reports segment taps', (tester) async {
    var index = 0;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => _host(
          SbSegmentedControl(
            segments: const ['Day', 'Week', 'Month'],
            selectedIndex: index,
            onSegmentChanged: (next) => setState(() => index = next),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Week'));
    await tester.pump();
    expect(index, 1);
  });

  testWidgets('SbSegmentedControl ignores taps when disabled', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(
        SbSegmentedControl(
          segments: const ['A', 'B'],
          selectedIndex: 0,
          enabled: false,
          onSegmentChanged: (_) => calls++,
        ),
      ),
    );
    await tester.tap(find.text('B'));
    await tester.pump();
    expect(calls, 0);
  });

  testWidgets('SbSlidingSegmentedControl slides between segments', (
    tester,
  ) async {
    var index = 0;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => _host(
          SbSlidingSegmentedControl(
            segments: const ['One', 'Two', 'Three'],
            onValueChanged: (next) => setState(() => index = next),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Three'));
    await tester.pumpAndSettle();
    expect(index, 2);
    expect(tester.takeException(), isNull);
  });
}
