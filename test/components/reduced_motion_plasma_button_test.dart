import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_plasma_globe_button.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets('SbPlasmaGlobeButton holds its bolts with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        SbPlasmaGlobeButton(onTap: () {}, child: const Text('Plasma')),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbPlasmaGlobeButton animates with motion on', (tester) async {
    await tester.pumpWidget(
      _host(
        SbPlasmaGlobeButton(onTap: () {}, child: const Text('Plasma')),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('SbPlasmaGlobeButton still taps with motion off', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbPlasmaGlobeButton(onTap: () => taps++, child: const Text('Plasma')),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Plasma'));
    expect(taps, 1);
  });
}
