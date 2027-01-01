import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_glassmorphism_card.dart';

Widget _host(Widget child) =>
    MaterialApp(home: Scaffold(body: Center(child: child)));

/// Widget tests for glassmorphism card fallbacks: blur toggling, collapsed
/// sigma, NaN inputs and opacity clamping.
void main() {
  testWidgets('SbGlassmorphismCard blurs when the sigma is positive', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbGlassmorphismCard(
          blurSigma: 10,
          child: Text('content'),
        ),
      ),
    );
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbGlassmorphismCard skips the backdrop layer when the blur collapses', (
    tester,
  ) async {
    // A zero sigma must not allocate the expensive save layer for a no-op
    // blur; the plain tinted surface is rendered instead.
    await tester.pumpWidget(
      _host(
        const SbGlassmorphismCard(
          blurSigma: 0,
          child: Text('content'),
        ),
      ),
    );
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.text('content'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbGlassmorphismCard tolerates NaN blur and opacity', (
    tester,
  ) async {
    // NaN sigma collapses to zero (plain path) and NaN opacity falls back
    // to the default instead of reaching withValues().
    await tester.pumpWidget(
      _host(
        const SbGlassmorphismCard(
          blurSigma: double.nan,
          opacity: double.nan,
          child: Text('content'),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('SbGlassmorphismCard clamps out-of-range opacity', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbGlassmorphismCard(
          blurSigma: 0,
          opacity: 5,
          child: Text('content'),
        ),
      ),
    );
    final container = tester.widget<Container>(find.byType(Container).first);
    final decoration = container.decoration! as BoxDecoration;
    expect(decoration.color!.a, 1.0);
    expect(tester.takeException(), isNull);
  });
}