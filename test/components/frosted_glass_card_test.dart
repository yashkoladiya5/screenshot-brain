import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_frosted_glass_card.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: disableAnimations,
      ),
      child: Scaffold(body: Center(child: child)),
    ),
  ),
);

Finder _blur(WidgetTester tester) => find.descendant(
  of: find.byType(SbFrostedGlassCard),
  matching: find.byType(BackdropFilter),
);

/// Widget tests for the frosted glass card: backdrop blur defaults, zero blur,
/// reduced-motion tint, accessibility flag, opacity clamping and geometry.
void main() {
  testWidgets('uses a backdrop blur by default', (tester) async {
    await tester.pumpWidget(
      _host(const SbFrostedGlassCard(child: Text('GLASS'))),
    );
    expect(find.text('GLASS'), findsOneWidget);
    expect(_blur(tester), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('zero blur skips the backdrop layer', (tester) async {
    await tester.pumpWidget(
      _host(const SbFrostedGlassCard(blur: 0, child: Text('GLASS'))),
    );
    expect(_blur(tester), findsNothing);
    expect(find.text('GLASS'), findsOneWidget);
  });

  testWidgets('reduced motion falls back to a solid tint', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbFrostedGlassCard(child: Text('GLASS')),
        disableAnimations: true,
      ),
    );
    expect(_blur(tester), findsNothing);
    expect(find.text('GLASS'), findsOneWidget);
  });

  testWidgets('respectAccessibility false keeps the blur', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbFrostedGlassCard(
          respectAccessibility: false,
          child: Text('GLASS'),
        ),
        disableAnimations: true,
      ),
    );
    expect(_blur(tester), findsOneWidget);
  });

  testWidgets('clamps opacity and tolerates degenerate size', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbFrostedGlassCard(
          opacity: 4,
          width: -10,
          height: double.nan,
          child: Text('GLASS'),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('GLASS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
