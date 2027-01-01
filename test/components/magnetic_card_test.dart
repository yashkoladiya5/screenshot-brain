import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_magnetic_card.dart';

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

Offset _cardOffset(WidgetTester tester) {
  final transform = tester.widget<Transform>(
    find
        .descendant(
          of: find.byType(SbMagneticCard),
          matching: find.byType(Transform),
        )
        .first,
  );
  final v = transform.transform.getTranslation();
  return Offset(v.x, v.y);
}

/// Widget tests for the magnetic card: pointer pull/reset, reduced motion and
/// degenerate dimensions.
void main() {
  testWidgets('hovering pulls the card toward the pointer and exit resets it',
      (tester) async {
    await tester.pumpWidget(
      _host(const SbMagneticCard(child: SizedBox(width: 100, height: 60))),
    );
    final center = tester.getCenter(find.byType(SbMagneticCard));
    expect(_cardOffset(tester), Offset.zero);

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(gesture.removePointer);
    await gesture.addPointer(location: center);
    await tester.pump();
    await gesture.moveTo(center + const Offset(80, 40));
    await tester.pump(const Duration(milliseconds: 50));

    final moved = _cardOffset(tester);
    expect(moved.dx, greaterThan(0));
    expect(moved.dy, greaterThan(0));

    // Leaving the card springs the offset back to zero.
    await gesture.moveTo(const Offset(0, 0));
    await tester.pumpAndSettle();
    expect(_cardOffset(tester), Offset.zero);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion keeps the card still on hover', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbMagneticCard(child: SizedBox(width: 100, height: 60)),
        disableAnimations: true,
      ),
    );
    final center = tester.getCenter(find.byType(SbMagneticCard));
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(gesture.removePointer);
    await gesture.addPointer(location: center);
    await tester.pump();
    await gesture.moveTo(center + const Offset(80, 40));
    await tester.pump(const Duration(milliseconds: 50));
    expect(_cardOffset(tester), Offset.zero);
  });

  testWidgets('tolerates degenerate dimensions', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbMagneticCard(
          width: -10,
          height: 0,
          magneticStrength: double.nan,
          child: SizedBox(width: 50, height: 50),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);
  });
}
