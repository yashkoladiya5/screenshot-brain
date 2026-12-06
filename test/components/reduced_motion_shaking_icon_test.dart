import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_shaking_icon.dart';

Widget _host(Widget child, {required bool disableAnimations}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(400, 400),
        disableAnimations: disableAnimations,
      ),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  testWidgets('SbShakingIcon rests when motion is disabled', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbShakingIcon(icon: Icons.notifications, isShaking: true),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(find.byIcon(Icons.notifications), findsOneWidget);
  });

  testWidgets('SbShakingIcon shakes when motion is allowed', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbShakingIcon(icon: Icons.notifications, isShaking: true),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
