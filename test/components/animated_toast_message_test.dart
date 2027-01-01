import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_toast_message.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

/// Widget tests for the animated toast message: auto-dismiss, tap dismiss,
/// live-region announcement and negative hold clamping.
void main() {
  testWidgets('SbAnimatedToastMessage dismisses itself after the hold', (
    tester,
  ) async {
    var dismissed = 0;
    await tester.pumpWidget(
      _host(
        SbAnimatedToastMessage(
          message: 'Saved!',
          displayDuration: const Duration(milliseconds: 200),
          onDismissed: () => dismissed++,
        ),
      ),
    );
    expect(find.text('Saved!'), findsOneWidget);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(dismissed, 1);
  });

  testWidgets('SbAnimatedToastMessage dismisses early on tap', (tester) async {
    var dismissed = 0;
    await tester.pumpWidget(
      _host(
        SbAnimatedToastMessage(
          message: 'Saved!',
          displayDuration: const Duration(seconds: 30),
          onDismissed: () => dismissed++,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 700));
    await tester.tap(find.text('Saved!'));
    await tester.pumpAndSettle();
    expect(dismissed, 1);
  });

  testWidgets('SbAnimatedToastMessage announces itself as a live region', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        SbAnimatedToastMessage(
          message: 'Saved!',
          onDismissed: () {},
        ),
      ),
    );
    final node = tester.getSemantics(find.bySemanticsLabel(RegExp('Saved!')));
    expect(node.flagsCollection.isLiveRegion, isTrue);
    semantics.dispose();
  });

  testWidgets('SbAnimatedToastMessage handles a negative hold duration', (
    tester,
  ) async {
    var dismissed = 0;
    await tester.pumpWidget(
      _host(
        SbAnimatedToastMessage(
          message: 'Oops',
          displayDuration: const Duration(milliseconds: -500),
          onDismissed: () => dismissed++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();
    expect(dismissed, 1);
  });
}
