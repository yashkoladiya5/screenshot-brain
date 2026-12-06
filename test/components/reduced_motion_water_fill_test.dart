import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_water_fill_progress.dart';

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
  testWidgets('SbWaterFillProgress freezes its surface with motion off', (tester) async {
    await tester.pumpWidget(
      _host(const SbWaterFillProgress(progress: 0.6), disableAnimations: true),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbWaterFillProgress ripples with motion on', (tester) async {
    await tester.pumpWidget(
      _host(const SbWaterFillProgress(progress: 0.6), disableAnimations: false),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('SbWaterFillProgress still displays its percentage', (tester) async {
    await tester.pumpWidget(
      _host(const SbWaterFillProgress(progress: 0.42), disableAnimations: true),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('42'), findsOneWidget);
  });
}
