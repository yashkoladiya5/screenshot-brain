import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_scrolling_text_ticker.dart';

Widget _host(Widget child, {required bool disableAnimations}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(120, 400),
        disableAnimations: disableAnimations,
      ),
      child: Scaffold(body: SizedBox(width: 120, child: child)),
    ),
  );
}

void main() {
  testWidgets('SbScrollingTextTicker shows one static line with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbScrollingTextTicker(
          text: 'A long ticker label that will not fit on screen',
        ),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('A long ticker label that will not fit on screen'),
      findsOneWidget,
    );
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbScrollingTextTicker duplicates its row when motion is on', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbScrollingTextTicker(
          text: 'A long ticker label that will not fit on screen',
        ),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(
      find.text('A long ticker label that will not fit on screen'),
      findsNWidgets(2),
    );
  });
}
