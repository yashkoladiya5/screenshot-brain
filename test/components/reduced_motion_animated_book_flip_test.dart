import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_book_flip.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 600),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for the animated book flip: instant page turn with reduced
/// motion, current-page announcement and shrinking-page index clamping.
void main() {
  testWidgets('SbAnimatedBookFlip turns pages instantly with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbAnimatedBookFlip(
          pages: const [Text('PAGE 1'), Text('PAGE 2'), Text('PAGE 3')],
        ),
        disableAnimations: true,
      ),
    );
    expect(find.text('PAGE 1'), findsOneWidget);

    await tester.fling(find.text('PAGE 1'), const Offset(-400, 0), 1200);
    await tester.pump();
    expect(find.text('PAGE 2'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbAnimatedBookFlip announces the current page', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        SbAnimatedBookFlip(
          pages: const [Text('PAGE 1'), Text('PAGE 2')],
        ),
        disableAnimations: true,
      ),
    );
    expect(find.bySemanticsLabel(RegExp('Book')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('SbAnimatedBookFlip clamps the index when pages shrink', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbAnimatedBookFlip(
          pages: const [Text('PAGE 1'), Text('PAGE 2'), Text('PAGE 3')],
        ),
        disableAnimations: true,
      ),
    );
    await tester.fling(find.text('PAGE 1'), const Offset(-400, 0), 1200);
    await tester.pump();
    await tester.fling(find.text('PAGE 2'), const Offset(-400, 0), 1200);
    await tester.pump();
    expect(find.text('PAGE 3'), findsOneWidget);

    // Shrink the list while sitting on the last page: the state must clamp
    // instead of building out of range.
    await tester.pumpWidget(
      _host(
        SbAnimatedBookFlip(
          pages: const [Text('PAGE 1'), Text('PAGE 2')],
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('PAGE 2'), findsOneWidget);
  });
}
