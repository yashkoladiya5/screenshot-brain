import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_shimmer.dart';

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
  testWidgets('SbShimmer does not animate when motion is disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbShimmer(child: SizedBox(width: 120, height: 20)),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbShimmer keeps animating when motion is allowed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbShimmer(child: SizedBox(width: 120, height: 20)),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('SbShimmer still paints its child', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbShimmer(
          child: SizedBox(key: Key('shimmerChild'), width: 80, height: 10),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('shimmerChild')), findsOneWidget);
  });
}
