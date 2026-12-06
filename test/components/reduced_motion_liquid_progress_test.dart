import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_liquid_progress.dart';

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
  testWidgets('SbLiquidProgress freezes its wave with motion off', (tester) async {
    await tester.pumpWidget(
      _host(const SbLiquidProgress(value: 0.5), disableAnimations: true),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbLiquidProgress waves with motion on', (tester) async {
    await tester.pumpWidget(
      _host(const SbLiquidProgress(value: 0.5), disableAnimations: false),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('SbLiquidProgress keeps its percentage label', (tester) async {
    await tester.pumpWidget(
      _host(const SbLiquidProgress(value: 0.5), disableAnimations: true),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('50'), findsOneWidget);
  });
}
