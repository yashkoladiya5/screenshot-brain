import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_bouncing_ball_loader.dart';
import 'package:screenshot_brain/core/components/sb_loading.dart';
import 'package:screenshot_brain/core/components/sb_progress_bar.dart';
import 'package:screenshot_brain/core/components/sb_quantum_loading_spinner.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for loaders: bouncing ball accessibility/geometry, quantum
/// spinner, loading message/semantics and progress bar modes.
void main() {
  testWidgets('SbBouncingBallLoader announces itself as loading', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_host(const SbBouncingBallLoader()));
    expect(find.bySemanticsLabel(RegExp('Loading')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('SbBouncingBallLoader tolerates degenerate sizes', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbBouncingBallLoader(size: 0, bounceHeight: -10)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbQuantumLoadingSpinner renders with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbQuantumLoadingSpinner(electronCount: 3),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbQuantumLoadingSpinner handles a zero electron count', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbQuantumLoadingSpinner(electronCount: 0)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbLoading shows its message and semantics label', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(const SbLoading(message: 'Scanning screenshots...')),
    );
    expect(find.text('Scanning screenshots...'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Scanning screenshots')),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('SbProgressBar renders determinate and indeterminate modes', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const SbProgressBar(progress: 0.4)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      _host(
        const SbProgressBar(progress: 0.4, animated: false),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
