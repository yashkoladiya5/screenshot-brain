import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_like_button.dart';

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
  testWidgets('SbLikeButton toggles without a bounce with motion off', (
    tester,
  ) async {
    bool? liked;
    await tester.pumpWidget(
      _host(
        SbLikeButton(onLikeChanged: (value) => liked = value),
        disableAnimations: true,
      ),
    );
    await tester.tap(find.byType(SbLikeButton));
    await tester.pumpAndSettle();
    expect(liked, isTrue);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbLikeButton reports a second tap with motion off', (
    tester,
  ) async {
    final values = <bool>[];
    await tester.pumpWidget(
      _host(
        SbLikeButton(onLikeChanged: values.add),
        disableAnimations: true,
      ),
    );
    await tester.tap(find.byType(SbLikeButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SbLikeButton));
    await tester.pumpAndSettle();
    expect(values, [true, false]);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbLikeButton animates its heart when motion is allowed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbLikeButton(onLikeChanged: (_) {}),
        disableAnimations: false,
      ),
    );
    await tester.tap(find.byType(SbLikeButton));
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
