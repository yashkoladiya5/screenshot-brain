import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_morphing_fab.dart';
import 'package:screenshot_brain/core/components/sb_collapsible_panel.dart';
import 'package:screenshot_brain/core/components/sb_elastic_radial_menu.dart';
import 'package:screenshot_brain/core/components/sb_foldable_list.dart';
import 'package:screenshot_brain/core/components/sb_foldable_menu.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Reduced-motion tests for collapsible panel, foldable list/menu, morphing FAB
/// and elastic radial menu snapping open.
void main() {
  testWidgets('SbCollapsiblePanel snaps open with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbCollapsiblePanel(
          header: Text('Header'),
          body: Text('Body'),
        ),
        disableAnimations: true,
      ),
    );
    await tester.tap(find.text('Header'));
    await tester.pumpAndSettle();
    expect(find.text('Body'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbFoldableList snaps open with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbFoldableList(
          header: Text('Header'),
          items: [Text('One'), Text('Two')],
        ),
        disableAnimations: true,
      ),
    );
    await tester.tap(find.text('Header'));
    await tester.pumpAndSettle();
    expect(find.text('One'), findsOneWidget);
    expect(find.text('Two'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbAnimatedMorphingFab snaps open with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbAnimatedMorphingFab(
          icon: Icons.add,
          expandedContent: const Text('Expanded'),
        ),
        disableAnimations: true,
      ),
    );
    await tester.tap(find.byType(SbAnimatedMorphingFab));
    await tester.pumpAndSettle();
    expect(find.text('Expanded'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbElasticRadialMenu snaps open with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        SbElasticRadialMenu(
          centerButton: const Icon(Icons.add),
          menuItems: const [Icon(Icons.home), Icon(Icons.settings)],
        ),
        disableAnimations: true,
      ),
    );
    await tester.tap(find.byType(SbElasticRadialMenu));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.home), findsOneWidget);
    expect(find.byIcon(Icons.settings), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbFoldableMenu snaps open with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        SbFoldableMenu(
          header: Text('Header'),
          children: [Text('One'), Text('Two')],
        ),
        disableAnimations: true,
      ),
    );
    await tester.tap(find.text('Header'));
    await tester.pumpAndSettle();
    expect(find.text('One'), findsOneWidget);
    expect(find.text('Two'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
