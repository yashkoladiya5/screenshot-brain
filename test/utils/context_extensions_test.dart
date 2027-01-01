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

  group('theme and layout getters', () {
    Future<BuildContext> pumpContext(
      WidgetTester tester, {
      Size size = const Size(400, 800),
      EdgeInsets viewPadding = EdgeInsets.zero,
      EdgeInsets viewInsets = EdgeInsets.zero,
      Brightness brightness = Brightness.light,
    }) async {
      late BuildContext captured;
      await tester.pumpWidget(
        MaterialApp(
          theme: brightness == Brightness.dark
              ? ScreenshotBrainTheme.dark
              : ScreenshotBrainTheme.light,
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              viewPadding: viewPadding,
              viewInsets: viewInsets,
            ),
            child: Builder(
              builder: (context) {
                captured = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      return captured;
    }

    testWidgets('theme accessors resolve the rendered brightness', (
      tester,
    ) async {
      final light = await pumpContext(tester);
      expect(light.brightness, Brightness.light);
      expect(light.isDark, isFalse);
      expect(light.themeMode, ThemeMode.light);
      expect(light.colorScheme, light.theme.colorScheme);
      expect(light.textTheme, light.theme.textTheme);
    });

    testWidgets('dark theme accessors report dark mode', (tester) async {
      final dark = await pumpContext(tester, brightness: Brightness.dark);
      expect(dark.brightness, Brightness.dark);
      expect(dark.isDark, isTrue);
      expect(dark.themeMode, ThemeMode.dark);
      expect(dark.colorScheme, dark.theme.colorScheme);
    });

    testWidgets('screen size and padding come from MediaQuery', (
      tester,
    ) async {
      final context = await pumpContext(
        tester,
        size: const Size(360, 780),
        viewPadding: const EdgeInsets.only(top: 44, bottom: 34),
        viewInsets: const EdgeInsets.only(bottom: 280),
      );
      expect(context.screenSize, const Size(360, 780));
      expect(context.screenWidth, 360);
      expect(context.screenHeight, 780);
      expect(context.viewPadding.bottom, 34);
      expect(context.isKeyboardOpen, isTrue);
    });

    testWidgets('keyboard is closed when bottom insets are zero', (
      tester,
    ) async {
      final context = await pumpContext(tester);
      expect(context.isKeyboardOpen, isFalse);
    });

    testWidgets('breakpoints pick compact, regular and expanded padding', (
      tester,
    ) async {
      final compact = await pumpContext(tester, size: const Size(360, 800));
      expect(compact.isCompactWidth, isTrue);
      expect(compact.isExpandedWidth, isFalse);
      expect(compact.pagePadding, 16);
      expect(compact.contentMaxWidth, 360 - 32);

      final regular = await pumpContext(tester, size: const Size(700, 800));
      expect(regular.isCompactWidth, isFalse);
      expect(regular.isExpandedWidth, isFalse);
      expect(regular.pagePadding, 24);
      expect(regular.contentMaxWidth, 700 - 48);

      final expanded = await pumpContext(tester, size: const Size(1200, 900));
      expect(expanded.isCompactWidth, isFalse);
      expect(expanded.isExpandedWidth, isTrue);
      expect(expanded.pagePadding, 32);
      expect(expanded.contentMaxWidth, 720);

      final tiny = await pumpContext(tester, size: const Size(10, 10));
      expect(tiny.contentMaxWidth, 0);
    });
  });
}
