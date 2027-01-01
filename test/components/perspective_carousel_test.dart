import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_3d_perspective_carousel.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for the 3D perspective carousel: items rendering, drag spin and
/// settle, reduced-motion snap and carousel semantics.
void main() {
  testWidgets('Sb3dPerspectiveCarousel renders every item', (tester) async {
    await tester.pumpWidget(
      _host(
        Sb3dPerspectiveCarousel(
          items: const [Text('ITEM 1'), Text('ITEM 2'), Text('ITEM 3')],
        ),
      ),
    );
    await tester.pump();
    expect(find.text('ITEM 1'), findsOneWidget);
    expect(find.text('ITEM 2'), findsOneWidget);
    expect(find.text('ITEM 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sb3dPerspectiveCarousel spins on drag and settles', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        Sb3dPerspectiveCarousel(
          items: const [Text('ITEM 1'), Text('ITEM 2'), Text('ITEM 3')],
        ),
      ),
    );
    await tester.drag(
      find.byType(Sb3dPerspectiveCarousel),
      const Offset(120, 0),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sb3dPerspectiveCarousel snaps instantly with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        Sb3dPerspectiveCarousel(
          items: const [Text('ITEM 1'), Text('ITEM 2'), Text('ITEM 3')],
        ),
        disableAnimations: true,
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(Sb3dPerspectiveCarousel)),
    );
    await gesture.moveBy(const Offset(100, 0));
    await tester.pump();
    await gesture.up();
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sb3dPerspectiveCarousel is announced as a carousel', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        Sb3dPerspectiveCarousel(
          items: const [Text('ITEM 1'), Text('ITEM 2')],
        ),
      ),
    );
    expect(
      find.bySemanticsLabel(RegExp('Rotating carousel')),
      findsOneWidget,
    );
    semantics.dispose();
  });
}
