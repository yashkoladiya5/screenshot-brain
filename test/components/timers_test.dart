import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_scrolling_text_ticker.dart';
import 'package:screenshot_brain/core/components/sb_staggered_list.dart';
import 'package:screenshot_brain/core/components/sb_toast_notification.dart';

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
  testWidgets('SbToastNotification auto-dismisses after its duration', (
    tester,
  ) async {
    var dismissed = 0;
    await tester.pumpWidget(
      _host(
        SbToastNotification(
          title: 'Saved',
          message: 'Expense stored',
          duration: const Duration(milliseconds: 300),
          onDismissed: () => dismissed++,
        ),
      ),
    );
    expect(find.text('Saved'), findsOneWidget);
    // The hold timer starts only after the 400ms entrance animation; pump
    // generously past entrance + hold + exit.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 1000));
    expect(dismissed, 1);
  });

  testWidgets('SbToastNotification cancels its timer when unmounted', (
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
    // Unmount before the duration elapses: the timer must be cancelled so
    // the callback never fires against a dead tree.
    await tester.pumpWidget(_host(const SizedBox()));
    await tester.pump(const Duration(seconds: 31));
    expect(dismissed, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbScrollingTextTicker scrolls and disposes cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 160,
          child: SbScrollingTextTicker(text: 'A very long ticker headline'),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(_host(const SizedBox()));
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbStaggeredList reveals its children after the delay', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbStaggeredList(
          delay: Duration(milliseconds: 40),
          children: [Text('ROW 1'), Text('ROW 2')],
        ),
      ),
    );
    expect(find.text('ROW 1'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbStaggeredList tolerates disposal before the delay', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbStaggeredList(
          delay: Duration(seconds: 5),
          children: [Text('ROW 1')],
        ),
      ),
    );
    await tester.pumpWidget(_host(const SizedBox()));
    await tester.pump(const Duration(seconds: 6));
    expect(tester.takeException(), isNull);
  });
}
