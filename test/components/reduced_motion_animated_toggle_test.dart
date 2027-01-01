import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_toggle.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget test confirming the animated toggle renders without motion when
/// reduced motion is on.
void main() {
  testWidgets('SbAnimatedToggle renders without motion with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbAnimatedToggle(value: false, onChanged: (_) {}),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
