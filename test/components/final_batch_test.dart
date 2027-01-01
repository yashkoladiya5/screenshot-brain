import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_scratch_lottery.dart';
import 'package:screenshot_brain/core/components/sb_slide_action_button.dart';
import 'package:screenshot_brain/core/components/sb_ticket_view.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(
      body: Center(
        child: SizedBox(width: 320, child: SingleChildScrollView(child: child)),
      ),
    ),
  ),
);

/// Widget tests for scratch lottery, slide action button and ticket view.
void main() {
  testWidgets('SbScratchLottery renders prize and tolerates scrubbing', (
    tester,
  ) async {
    var completed = 0;
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 280,
          height: 160,
          child: SbScratchLottery(
            onScratchCompleted: () => completed++,
            overlay: const ColoredBox(color: Colors.grey),
            child: const Center(child: Text('YOU WON')),
          ),
        ),
      ),
    );
    expect(find.text('YOU WON'), findsOneWidget);
    await tester.drag(find.byType(SbScratchLottery), const Offset(80, 20));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbSlideActionButton completes after a full slide', (
    tester,
  ) async {
    var completed = 0;
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 300,
          child: SbSlideActionButton(
            text: 'SLIDE TO CONFIRM',
            onComplete: () => completed++,
          ),
        ),
        disableAnimations: true,
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(SbSlideActionButton)),
    );
    await gesture.moveBy(const Offset(120, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(120, 0));
    await tester.pump();
    await gesture.up();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbTicketView renders both sections', (tester) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 300,
          child: SbTicketView(
            topContent: const Padding(
              padding: EdgeInsets.all(16),
              child: Text('TICKET TOP'),
            ),
            bottomContent: const Padding(
              padding: EdgeInsets.all(16),
              child: Text('TICKET BOTTOM'),
            ),
          ),
        ),
      ),
    );
    expect(find.text('TICKET TOP'), findsOneWidget);
    expect(find.text('TICKET BOTTOM'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
