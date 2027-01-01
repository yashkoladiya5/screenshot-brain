import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/features/splash/screens/splash_screen.dart';

/// Widget tests for reduced motion on the splash screen: instant composition
/// when animations are disabled and a running intro otherwise.
void main() {
  testWidgets('SplashScreen composes instantly when motion is disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: SplashScreen(),
        ),
      ),
    );

    final fade = tester.widget<FadeTransition>(
      find.descendant(
        of: find.byType(SplashScreen),
        matching: find.byType(FadeTransition),
      ),
    );
    expect(fade.opacity.value, 1.0);

    // Disposing the splash cancels its navigation timer so the test ends with
    // no pending timers.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('SplashScreen starts its intro when motion is allowed', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: false),
          child: SplashScreen(),
        ),
      ),
    );

    final fade = tester.widget<FadeTransition>(
      find.descendant(
        of: find.byType(SplashScreen),
        matching: find.byType(FadeTransition),
      ),
    );
    expect(fade.opacity.value, lessThan(1.0));

    await tester.pumpWidget(const SizedBox());
  });
}
