import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/utils/theme_utils.dart';

/// Tests for [ThemeUtils]: brightness lookups, readable/clamped color pairs,
/// divider and surface fallbacks, card elevation clamping and panel records.
void main() {
  testWidgets('theme lookups follow the ambient brightness', (tester) async {
    late BuildContext darkContext;
    late BuildContext lightContext;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Builder(
          builder: (context) {
            darkContext = context;
            return const SizedBox();
          },
        ),
      ),
    );
    expect(ThemeUtils.isDarkMode(darkContext), isTrue);
    expect(ThemeUtils.isLightMode(darkContext), isFalse);
    expect(ThemeUtils.brightnessOf(darkContext), Brightness.dark);
    expect(
      ThemeUtils.dynamicColor(
        darkContext,
        light: Colors.white,
        dark: Colors.black,
      ),
      Colors.black,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.light(),
        home: Builder(
          builder: (context) {
            lightContext = context;
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(ThemeUtils.isDarkMode(lightContext), isFalse);
    expect(ThemeUtils.brightnessOf(lightContext), Brightness.light);
  });

  testWidgets('color helpers produce readable, clamped pairs', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Builder(
          builder: (ctx) {
            context = ctx;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(ThemeUtils.tint(Colors.blue, opacity: 5).a, 1.0);
    expect(ThemeUtils.tint(Colors.blue, opacity: -1).a, 0.0);
    expect(ThemeUtils.inkOn(Colors.black), Colors.white);
    expect(ThemeUtils.readableColorOn(Colors.black), Colors.white);
    expect(
      ThemeUtils.readableColorOn(
        Colors.black,
        light: Colors.blue,
        dark: Colors.yellow,
      ),
      Colors.yellow,
      reason: 'custom ink candidates must be compared by contrast',
    );
    final (fill, ink) = ThemeUtils.statusPair(context, Colors.blue);
    expect(fill.a, closeTo(0.14, 0.001));
    expect(ink, isNotNull);
    expect(ThemeUtils.panelColors(context).$1, isNotNull);
    expect(ThemeUtils.surfaceGradient(context).colors, hasLength(2));
    expect(
      ThemeUtils.cardElevation(context, preferred: 99),
      lessThanOrEqualTo(3),
    );
    expect(
      ThemeUtils.panelColors(context).panelDecoration,
      isA<BoxDecoration>(),
    );
  });

  group('dividerColor', () {
    Future<BuildContext> pumpWith(WidgetTester tester, ThemeData theme) async {
      late BuildContext captured;
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Builder(
            builder: (context) {
              captured = context;
              return const SizedBox();
            },
          ),
        ),
      );
      return captured;
    }

    testWidgets('uses dividerTheme color when the theme sets one', (
      tester,
    ) async {
      final context = await pumpWith(
        tester,
        ThemeData(
          dividerColor: Colors.red,
          dividerTheme: const DividerThemeData(color: Colors.green),
        ),
      );
      expect(ThemeUtils.dividerColor(context), Colors.green);
    });

    testWidgets('uses the theme dividerColor when it is visible', (
      tester,
    ) async {
      final context = await pumpWith(
        tester,
        ThemeData(dividerColor: Colors.red),
      );
      expect(ThemeUtils.dividerColor(context), Colors.red);
    });

    testWidgets('falls back to outlineVariant for a transparent divider', (
      tester,
    ) async {
      final context = await pumpWith(
        tester,
        ThemeData(dividerColor: Colors.transparent),
      );
      expect(
        ThemeUtils.dividerColor(context),
        Theme.of(context).colorScheme.outlineVariant,
      );
    });
  });

  group('surface and elevation helpers', () {
    Future<BuildContext> pumpWith(WidgetTester tester, ThemeData theme) async {
      late BuildContext captured;
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Builder(
            builder: (context) {
              captured = context;
              return const SizedBox();
            },
          ),
        ),
      );
      return captured;
    }

    testWidgets('cardSurface prefers the card theme color', (tester) async {
      final themed = await pumpWith(
        tester,
        ThemeData(cardTheme: const CardThemeData(color: Colors.purple)),
      );
      expect(ThemeUtils.cardSurface(themed), Colors.purple);
    });

    testWidgets('cardSurface falls back to the scheme surface', (tester) async {
      final fallback = await pumpWith(tester, ThemeData());
      expect(
        ThemeUtils.cardSurface(fallback),
        Theme.of(fallback).colorScheme.surface,
      );
    });

    testWidgets('cardElevation clamps to the theme maximum and sanitizes NaN', (
      tester,
    ) async {
      final context = await pumpWith(
        tester,
        ThemeData(cardTheme: const CardThemeData(elevation: 4)),
      );
      expect(ThemeUtils.cardElevation(context, preferred: 2), 2);
      expect(ThemeUtils.cardElevation(context, preferred: 9), 4);
      expect(ThemeUtils.cardElevation(context, preferred: -1), 0);
      expect(ThemeUtils.cardElevation(context, preferred: double.nan), 0);
      expect(ThemeUtils.cardElevation(context, preferred: double.infinity), 0);
    });

    testWidgets('surfaceGradient runs top to bottom through the surface', (
      tester,
    ) async {
      final context = await pumpWith(tester, ThemeData());
      final gradient = ThemeUtils.surfaceGradient(context);
      expect(gradient.begin, Alignment.topCenter);
      expect(gradient.end, Alignment.bottomCenter);
      final scheme = Theme.of(context).colorScheme;
      expect(gradient.colors, [scheme.surfaceContainerHigh, scheme.surface]);

      final (surface, border) = ThemeUtils.panelColors(context);
      expect(surface, ThemeUtils.cardSurface(context));
      expect(border.a, closeTo(0.5, 0.001));
      final decoration = (surface, border).panelDecoration;
      expect(decoration.color, surface);
      expect(decoration.borderRadius, BorderRadius.circular(12));
    });

    testWidgets('statusPair keeps the requested opacity', (tester) async {
      final context = await pumpWith(tester, ThemeData());
      final (fill, ink) = ThemeUtils.statusPair(
        context,
        Colors.green,
        opacity: 0.3,
      );
      expect(fill.a, closeTo(0.3, 0.001));
      expect(ink, ThemeUtils.inkOn(Colors.green));
      expect(ThemeUtils.readableColorOn(Colors.white), Colors.black);
    });
  });
}
