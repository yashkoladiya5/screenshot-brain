import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_list_wrapper.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 600),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: child),
  ),
);

/// Widget tests for the animated list wrapper: reduced-motion items, staggered
/// entry, negative durations and empty list.
void main() {
  testWidgets('SbAnimatedListWrapper shows every item with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedListWrapper(
          children: [Text('ONE'), Text('TWO'), Text('THREE')],
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(find.text('ONE'), findsOneWidget);
    expect(find.text('THREE'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbAnimatedListWrapper staggers when motion is allowed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedListWrapper(
          children: [Text('ONE'), Text('TWO')],
        ),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpAndSettle();
    expect(find.text('TWO'), findsOneWidget);
  });

  testWidgets('SbAnimatedListWrapper survives negative durations', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedListWrapper(
          staggerDuration: Duration(milliseconds: -50),
          itemDuration: Duration(milliseconds: -10),
          children: [Text('SAFE')],
        ),
        disableAnimations: false,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('SAFE'), findsOneWidget);
  });

  testWidgets('SbAnimatedListWrapper renders nothing for an empty list', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedListWrapper(children: []),
        disableAnimations: false,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
