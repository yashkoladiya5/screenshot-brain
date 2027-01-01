import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_page_curl.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: child),
  ),
);

/// Widget tests for the page curl: front page/turn on swipe, reduced-motion
/// settling and rapid swipes.
void main() {
  testWidgets('SbPageCurl renders the front page and turns on swipe', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbPageCurl(
          frontPage: ColoredBox(color: Colors.red, child: Text('FRONT')),
          backPage: ColoredBox(color: Colors.blue, child: Text('BACK')),
          underlyingPage:
              ColoredBox(color: Colors.green, child: Text('UNDER')),
        ),
      ),
    );
    expect(find.text('FRONT'), findsOneWidget);

    await tester.fling(find.text('FRONT'), const Offset(-300, 0), 1200);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbPageCurl settles instantly with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbPageCurl(
          frontPage: ColoredBox(color: Colors.red, child: Text('FRONT')),
          backPage: ColoredBox(color: Colors.blue, child: Text('BACK')),
          underlyingPage:
              ColoredBox(color: Colors.green, child: Text('UNDER')),
        ),
        disableAnimations: true,
      ),
    );
    await tester.fling(find.text('FRONT'), const Offset(-300, 0), 1200);
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbPageCurl survives rapid consecutive swipes', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbPageCurl(
          frontPage: ColoredBox(color: Colors.red, child: Text('FRONT')),
          backPage: ColoredBox(color: Colors.blue, child: Text('BACK')),
          underlyingPage:
              ColoredBox(color: Colors.green, child: Text('UNDER')),
        ),
      ),
    );
    await tester.fling(find.text('FRONT'), const Offset(-300, 0), 1200);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.fling(find.text('FRONT'), const Offset(-300, 0), 1200);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
