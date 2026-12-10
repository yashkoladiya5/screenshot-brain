import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_notification_badge.dart';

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
  testWidgets('SbNotificationBadge shows a bump instantly with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbNotificationBadge(count: 0, child: Icon(Icons.notifications)),
        disableAnimations: true,
      ),
    );
    await tester.pumpWidget(
      _host(
        const SbNotificationBadge(count: 3, child: Icon(Icons.notifications)),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('3'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbNotificationBadge clamps oversized counts with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbNotificationBadge(count: 120, child: Icon(Icons.notifications)),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('99+'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbNotificationBadge pops when motion is allowed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbNotificationBadge(count: 0, child: Icon(Icons.notifications)),
        disableAnimations: false,
      ),
    );
    await tester.pumpWidget(
      _host(
        const SbNotificationBadge(count: 3, child: Icon(Icons.notifications)),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
