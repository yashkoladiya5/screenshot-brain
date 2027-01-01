import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/widgets/sb_file_image.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

/// Widget tests for [SbFileImage]: skeleton placeholder, image semantics and
/// frame corner radius.
void main() {
  testWidgets('renders the skeleton placeholder before the first frame', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const SbFileImage(path: '/definitely/missing.png', decodeWidth: 64),
      ),
    );

    // The first build has no decoded frame, so the skeleton (and its icon)
    // must already cover the slot instead of leaving a blank hole.
    expect(find.byIcon(Icons.image_outlined), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('announces its semantic label as an image', (tester) async {
    final handle = tester.ensureSemantics();

    await tester.pumpWidget(
      _wrap(
        const SbFileImage(
          path: '/definitely/missing.png',
          decodeWidth: 64,
          semanticLabel: 'Receipt screenshot',
        ),
      ),
    );
    await tester.pump();

    expect(find.bySemanticsLabel('Receipt screenshot'), findsOneWidget);

    // The tester verifies semantics handles before addTearDown callbacks run,
    // so dispose here instead of registering a teardown.
    handle.dispose();
  });

  testWidgets('applies the requested corner radius to the frame', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        SbFileImage(
          path: '/definitely/missing.png',
          decodeWidth: 64,
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );

    final clip = tester.widget<ClipRRect>(find.byType(ClipRRect));
    expect(clip.borderRadius, BorderRadius.circular(12));
  });
}
