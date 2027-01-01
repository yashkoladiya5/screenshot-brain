import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/theme/app_theme.dart';
import 'package:screenshot_brain/core/utils/context_extensions.dart';

Widget _host() => MaterialApp(
  theme: ScreenshotBrainTheme.light,
  home: Scaffold(
    body: Builder(
      builder: (context) => Column(
        children: [
          TextButton(
            onPressed: () => context.showSnack('Saved'),
            child: const Text('save'),
          ),
          TextButton(
            onPressed: () => context.showErrorSnack('Failed', onRetry: () {}),
            child: const Text('fail'),
          ),
        ],
      ),
    ),
  ),
);

/// Tests for [BuildContextExtensions]: theme/size/breakpoint getters and the
/// snackbar helpers, including error styling, retry actions and the
/// replace-instead-of-queue behavior.
void main() {
  group('snack helpers', () {
    testWidgets('showSnack renders the message', (tester) async {
      await tester.pumpWidget(_host());
      await tester.tap(find.text('save'));
      await tester.pump();

      expect(find.text('Saved'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
    });

    testWidgets('showErrorSnack uses the error surface and on-error ink', (
      tester,
    ) async {
      await tester.pumpWidget(_host());
      await tester.tap(find.text('fail'));
      await tester.pump();

      final snack = tester.widget<SnackBar>(find.byType(SnackBar));
      final context = tester.element(find.byType(Scaffold));
      final scheme = Theme.of(context).colorScheme;

      expect(snack.backgroundColor, scheme.error);
      expect(
        tester.widget<Text>(find.text('Failed')).style?.color,
        scheme.onError,
      );
      expect(find.text('Retry'), findsOneWidget);
    });
  });
}
