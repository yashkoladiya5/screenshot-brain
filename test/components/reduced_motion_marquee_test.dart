import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_marquee_text.dart';

Widget _host(Widget child, {required bool disableAnimations}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(120, 400),
        disableAnimations: disableAnimations,
      ),
      child: Scaffold(
        body: SizedBox(width: 120, child: child),
      ),
    ),
  );
}

void main() {
  testWidgets('SbMarqueeText shows a single ellipsised line with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbMarqueeText(text: 'A very long label that cannot possibly fit'),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('A very long label that cannot possibly fit'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbMarqueeText duplicates its row when motion is allowed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbMarqueeText(text: 'A very long label that cannot possibly fit'),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(
      find.text('A very long label that cannot possibly fit'),
      findsNWidgets(2),
    );
  });
}
