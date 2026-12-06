import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_interactive_hologram.dart';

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
  testWidgets('SbInteractiveHologram freezes with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbInteractiveHologram(
          width: 160,
          height: 200,
          child: Text('Hologram'),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbInteractiveHologram scans with motion on', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbInteractiveHologram(
          width: 160,
          height: 200,
          child: Text('Hologram'),
        ),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
