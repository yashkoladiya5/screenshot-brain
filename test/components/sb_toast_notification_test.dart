import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_toast_notification.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbToastNotification renders its title and message', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbToastNotification(
          title: 'Saved',
          message: 'All changes are stored',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsOneWidget);
    expect(find.text('All changes are stored'), findsOneWidget);
  });

  testWidgets('SbToastNotification exposes one live-region label', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbToastNotification(title: 'Saved', message: 'All good'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Saved. All good'), findsOneWidget);
  });

  testWidgets('SbToastNotification dismisses via the close button', (
    tester,
  ) async {
    var dismissed = 0;
    await tester.pumpWidget(
      _host(
        SbToastNotification(
          title: 'Saved',
          duration: const Duration(seconds: 30),
          onDismissed: () => dismissed++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(dismissed, 1);
  });

  testWidgets('SbToastNotification auto-dismisses after its duration', (
    tester,
  ) async {
    var dismissed = 0;
    await tester.pumpWidget(
      _host(
        SbToastNotification(
          title: 'Saved',
          duration: const Duration(milliseconds: 500),
          onDismissed: () => dismissed++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(dismissed, 1);
  });

  testWidgets('SbToastNotification stays still with reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(400, 400),
            disableAnimations: true,
          ),
          child: const Scaffold(
            body: Center(
              child: SbToastNotification(
                title: 'Saved',
                duration: Duration(seconds: 30),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
