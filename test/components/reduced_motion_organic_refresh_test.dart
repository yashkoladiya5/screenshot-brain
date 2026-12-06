import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_organic_refresh_indicator.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: child),
  ),
);

void main() {
  testWidgets('SbOrganicRefreshIndicator settles with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        SbOrganicRefreshIndicator(
          onRefresh: () async {},
          child: ListView(
            children: const [SizedBox(height: 800, child: Text('Rows'))],
          ),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbOrganicRefreshIndicator animates with motion on', (tester) async {
    await tester.pumpWidget(
      _host(
        SbOrganicRefreshIndicator(
          onRefresh: () async {},
          child: ListView(
            children: const [SizedBox(height: 800, child: Text('Rows'))],
          ),
        ),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
