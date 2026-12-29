import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_ripple_background.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: disableAnimations,
      ),
      child: Scaffold(body: child),
    ),
  ),
);

void main() {
  group('SbRipple', () {
    test('grows, fades and dies at maxRadius', () {
      final ripple = SbRipple(const Offset(10, 10));
      expect(ripple.radius, 0);
      expect(ripple.opacity, 1);

      ripple.update(100);
      expect(ripple.radius, greaterThan(0));
      expect(ripple.opacity, lessThan(1));
      expect(ripple.isDead, isFalse);

      while (!ripple.isDead) {
        ripple.update(100);
      }
      expect(ripple.radius, greaterThanOrEqualTo(100));
      expect(ripple.opacity, 0);
    });
  });

  testWidgets('renders child and tolerates taps and pans', (tester) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 300,
          height: 300,
          child: SbRippleBackground(
            autoRipples: true,
            child: Center(child: Text('RIPPLES')),
          ),
        ),
      ),
    );
    expect(find.text('RIPPLES'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 50));

    await tester.tapAt(const Offset(100, 100));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.drag(find.byType(SbRippleBackground), const Offset(60, 40));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion freezes the controller but taps stay safe',
      (tester) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 200,
          height: 200,
          child: SbRippleBackground(child: Text('RIPPLES')),
        ),
        disableAnimations: true,
      ),
    );
    await tester.tapAt(const Offset(100, 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('RIPPLES'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
