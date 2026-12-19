import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_shimmer_skeleton.dart';

Widget _host(Widget child, {bool disableAnimations = true}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets('SbShimmerSkeleton announces its label and hides decorative ones', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(const SbShimmerSkeleton(width: 120, height: 20)),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);

    await tester.pumpWidget(
      _host(
        const SbShimmerSkeleton(
          width: 120,
          height: 20,
          semanticLabel: 'Loading receipt rows',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Loading receipt rows'), findsOneWidget);

    await tester.pumpWidget(
      _host(
        const SbShimmerSkeleton(
          width: 120,
          height: 20,
          semanticLabel: '   ',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Loading'), findsNothing);
    expect(find.bySemanticsLabel('Loading receipt rows'), findsNothing);
    semantics.dispose();
  });

  testWidgets('SbShimmerSkeleton sanitizes invalid geometry and zero duration', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbShimmerSkeleton(
          width: double.nan,
          height: double.infinity,
          borderRadius: -8,
          duration: Duration.zero,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.takeException(), isNull);
  });
}
