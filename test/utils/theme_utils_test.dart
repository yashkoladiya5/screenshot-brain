import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/utils/theme_utils.dart';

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
      ThemeUtils.dynamicColor(darkContext, light: Colors.white, dark: Colors.black),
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
    final (fill, ink) = ThemeUtils.statusPair(context, Colors.blue);
    expect(fill.a, closeTo(0.14, 0.001));
    expect(ink, isNotNull);
    expect(ThemeUtils.panelColors(context).$1, isNotNull);
    expect(ThemeUtils.surfaceGradient(context).colors, hasLength(2));
    expect(ThemeUtils.cardElevation(context, preferred: 99), lessThanOrEqualTo(3));
    expect(ThemeUtils.panelColors(context).panelDecoration, isA<BoxDecoration>());
  });
}
