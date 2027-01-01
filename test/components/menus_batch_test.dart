import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_morphing_fab_menu.dart';
import 'package:screenshot_brain/core/components/sb_origami_folding_menu.dart';
import 'package:screenshot_brain/core/components/sb_page_header.dart';
import 'package:screenshot_brain/core/components/sb_perspective_scroll.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(
      body: Center(
        child: SizedBox(width: 320, child: SingleChildScrollView(child: child)),
      ),
    ),
  ),
);

/// Widget tests for menu widgets: morphing FAB, origami folding menu, page
/// header without onBack and perspective scroll.
void main() {
  testWidgets('SbMorphingFabMenu opens and reveals its icons', (tester) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 300,
          height: 400,
          child: SbMorphingFabMenu(
            menuIcons: const [Icons.share, Icons.edit, Icons.delete],
            onMenuPressed: List.generate(3, (_) => () {}),
            menuLabels: const ['Share', 'Edit', 'Delete'],
          ),
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbOrigamiFoldingMenu folds open to its items', (tester) async {
    await tester.pumpWidget(
      _host(
        SbOrigamiFoldingMenu(
          menuItems: const [
            ListTile(title: Text('FOLD 1')),
            ListTile(title: Text('FOLD 2')),
          ],
          closedWidget: const Text('TAP TO OPEN'),
        ),
      ),
    );
    expect(find.text('TAP TO OPEN'), findsOneWidget);
    await tester.tap(find.text('TAP TO OPEN'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbPageHeader renders its copy', (tester) async {
    await tester.pumpWidget(
      _host(
        SbPageHeader(
          title: 'Expenses',
          subtitle: 'March 2026',
          onBack: () {},
          trailing: IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () {},
          ),
        ),
      ),
    );
    expect(find.text('Expenses'), findsOneWidget);
    expect(find.text('March 2026'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbPageHeader tolerates a missing onBack', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbPageHeader(title: 'Root', showBackButton: true),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbPerspectiveScroll renders children and scrolls', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          height: 400,
          child: SbPerspectiveScroll(
            children: const [
              Center(child: Text('PANE 1')),
              Center(child: Text('PANE 2')),
            ],
          ),
        ),
      ),
    );
    expect(find.text('PANE 1'), findsOneWidget);
    await tester.fling(find.text('PANE 1'), const Offset(0, -250), 1200);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
