import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_circular_progress.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for circular progress: reduced-motion final ring, animated sweep
/// and accessible percentage.
void main() {
  testWidgets('SbCircularProgress renders the final ring with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbCircularProgress(value: 0.75),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(find.text('75%'), findsOneWidget);
  });

  testWidgets('SbCircularProgress animates from zero when motion is allowed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbCircularProgress(value: 0.75),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('SbCircularProgress reports its percentage accessibly', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbCircularProgress(value: 0.4),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(find.text('40%'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('40% complete')), findsOneWidget);
  });
}
