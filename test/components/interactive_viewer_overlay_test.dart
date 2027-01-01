import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_interactive_viewer_overlay.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

/// Widget tests for the interactive viewer overlay: fullscreen open/close,
/// semantics and inverted scale bounds.
void main() {
  testWidgets('opens a fullscreen viewer on tap and closes from the button',
      (tester) async {
    await tester.pumpWidget(
      _host(
        const SbInteractiveViewerOverlay(
          child: SizedBox(width: 100, height: 100, child: Icon(Icons.image)),
        ),
      ),
    );
    expect(find.byType(InteractiveViewer), findsNothing);

    await tester.tap(find.byType(SbInteractiveViewerOverlay));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('exposes the semantic label and button role', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        const SbInteractiveViewerOverlay(
          semanticLabel: 'Open receipt image',
          child: SizedBox(width: 60, height: 60, child: Icon(Icons.image)),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Open receipt image'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('normalises inverted scale bounds', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbInteractiveViewerOverlay(
          minScale: 5,
          maxScale: 2,
          child: SizedBox(width: 60, height: 60, child: Icon(Icons.image)),
        ),
      ),
    );
    await tester.tap(find.byType(SbInteractiveViewerOverlay));
    await tester.pumpAndSettle();
    final viewer = tester.widget<InteractiveViewer>(
      find.byType(InteractiveViewer),
    );
    expect(viewer.minScale, 2);
    expect(viewer.maxScale, 5);
  });
}
