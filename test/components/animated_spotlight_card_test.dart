import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_spotlight_card.dart';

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

double _spotlightOpacity(WidgetTester tester) {
  final widget = tester.widget<AnimatedOpacity>(
    find
        .descendant(
          of: find.byType(SbAnimatedSpotlightCard),
          matching: find.byType(AnimatedOpacity),
        )
        .first,
  );
  return widget.opacity;
}

/// Widget tests for the spotlight card: hover activation/exit and
/// reduced-motion and bad-geometry tolerance.
void main() {
  testWidgets('hover activates the spotlight and exit hides it',
      (tester) async {
    await tester.pumpWidget(
      _host(const SbAnimatedSpotlightCard(child: Text('CARD'))),
    );
    expect(find.text('CARD'), findsOneWidget);
    expect(_spotlightOpacity(tester), 0.0);

    final center = tester.getCenter(find.byType(SbAnimatedSpotlightCard));
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(gesture.removePointer);
    await gesture.addPointer(location: center);
    await tester.pump();
    await gesture.moveTo(center + const Offset(20, 10));
    await tester.pumpAndSettle();
    expect(_spotlightOpacity(tester), 1.0);

    await gesture.moveTo(const Offset(0, 0));
    await tester.pumpAndSettle();
    expect(_spotlightOpacity(tester), 0.0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion ignores hover', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedSpotlightCard(child: Text('CARD')),
        disableAnimations: true,
      ),
    );
    final center = tester.getCenter(find.byType(SbAnimatedSpotlightCard));
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(gesture.removePointer);
    await gesture.addPointer(location: center);
    await tester.pump();
    await gesture.moveTo(center + const Offset(20, 10));
    await tester.pumpAndSettle();
    expect(_spotlightOpacity(tester), 0.0);
  });

  testWidgets('tolerates bad geometry for tests', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedSpotlightCard(
          width: double.nan,
          height: -10,
          spotlightRadius: -5,
          child: Text('CARD'),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('CARD'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
