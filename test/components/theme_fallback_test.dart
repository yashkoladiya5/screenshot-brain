import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_badge_alt.dart';
import 'package:screenshot_brain/core/components/sb_info_card.dart';
import 'package:screenshot_brain/core/components/sb_progress_stepper_vertical.dart';
import 'package:screenshot_brain/core/components/sb_status_dot.dart';

// Hosted under a plain MaterialApp theme on purpose: these components must
// not depend on the ScreenshotBrain theme extension being installed.
Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbStatusDot renders every status without the app theme', (
    tester,
  ) async {
    for (final state in SbStatusDotState.values) {
      await tester.pumpWidget(_host(SbStatusDot(state: state)));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'state $state');
    }
  });

  testWidgets('SbBadgeAlt renders every variant without the app theme', (
    tester,
  ) async {
    for (final type in SbBadgeAltType.values) {
      await tester.pumpWidget(
        _host(SbBadgeAlt(label: 'Badge', type: type)),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'type $type');
    }
  });

  testWidgets('SbInfoCard renders every tone without the app theme', (
    tester,
  ) async {
    for (final type in SbInfoCardType.values) {
      await tester.pumpWidget(
        _host(
          SbInfoCard(
            title: 'Heads up',
            description: 'Something happened',
            type: type,
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'type $type');
    }
  });

  testWidgets('SbProgressStepperVertical renders steps without the app theme', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbProgressStepperVertical(
          steps: [
            SbProgressStep(title: 'One', subtitle: 'done', isCompleted: true),
            SbProgressStep(title: 'Two', subtitle: 'pending', isActive: true),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(find.text('One'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
