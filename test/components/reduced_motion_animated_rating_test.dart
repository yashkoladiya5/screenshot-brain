import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_rating.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for animated rating: reduced-motion tap fill and animated stars
/// when motion is allowed.
void main() {
  testWidgets('SbAnimatedRating jumps to the tapped rating with motion off', (
    tester,
  ) async {
    int? rating;
    await tester.pumpWidget(
      _host(
        SbAnimatedRating(onRatingChanged: (value) => rating = value),
        disableAnimations: true,
      ),
    );
    await tester.tap(find.byIcon(Icons.star_outline_rounded).at(2));
    await tester.pumpAndSettle();
    expect(rating, 3);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbAnimatedRating fills the stars without animating with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedRating(initialRating: 2),
        disableAnimations: true,
      ),
    );
    await tester.tap(find.byIcon(Icons.star_outline_rounded).first);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(3));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbAnimatedRating animates its stars when motion is allowed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedRating(),
        disableAnimations: false,
      ),
    );
    await tester.tap(find.byIcon(Icons.star_outline_rounded).first);
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
