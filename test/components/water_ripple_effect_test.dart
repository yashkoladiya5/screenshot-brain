import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_water_ripple_effect.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: disableAnimations),
    child: Scaffold(body: Center(child: child)),
  ),
);

Widget _ripple({int maxRipples = 5}) => SizedBox(
  width: 200,
  height: 200,
  child: SbWaterRippleEffect(
    maxRipples: maxRipples,
    child: const ColoredBox(color: Colors.blue),
  ),
);

int _rippleVisuals(WidgetTester tester) => find
    .descendant(
      of: find.byType(SbWaterRippleEffect),
      matching: find.byType(AnimatedBuilder),
    )
    .evaluate()
    .length;

void main() {
  testWidgets('a tap adds a ripple that expires after its duration',
      (tester) async {
    await tester.pumpWidget(_host(_ripple()));
    expect(_rippleVisuals(tester), 0);

    await tester.tapAt(const Offset(400, 300));
    await tester.pump();
    expect(_rippleVisuals(tester), 1);

    await tester.pump(const Duration(seconds: 3));
    expect(_rippleVisuals(tester), 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion suppresses ripples', (tester) async {
    await tester.pumpWidget(
      _host(_ripple(), disableAnimations: true),
    );
    await tester.tapAt(const Offset(400, 300));
    await tester.pump();
    expect(_rippleVisuals(tester), 0);
  });

  testWidgets('the ripple pool never exceeds maxRipples', (tester) async {
    await tester.pumpWidget(_host(_ripple(maxRipples: 2)));
    for (var i = 0; i < 5; i++) {
      await tester.tapAt(const Offset(400, 300));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(_rippleVisuals(tester), lessThanOrEqualTo(2));
    expect(tester.takeException(), isNull);
  });
}
