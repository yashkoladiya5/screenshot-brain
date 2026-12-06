import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_gooey_button.dart';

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
  testWidgets('SbGooeyButton holds still with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        SbGooeyButton(onPressed: () {}, child: const Text('Gooey')),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbGooeyButton animates with motion on', (tester) async {
    await tester.pumpWidget(
      _host(
        SbGooeyButton(onPressed: () {}, child: const Text('Gooey')),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('SbGooeyButton still taps with motion off', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbGooeyButton(onPressed: () => taps++, child: const Text('Gooey')),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gooey'));
    expect(taps, 1);
  });
}
