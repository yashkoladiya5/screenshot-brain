import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_dot_indicator.dart';
import 'package:screenshot_brain/core/components/sb_dot_pagination.dart';
import 'package:screenshot_brain/core/components/sb_dynamic_island.dart';
import 'package:screenshot_brain/core/components/sb_elastic_bounce_button.dart';
import 'package:screenshot_brain/core/components/sb_expanding_fab.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets('SbDotIndicator renders dots and clamps its index', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbDotIndicator(itemCount: 4, currentIndex: 9),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      _host(const SbDotIndicator(itemCount: 1, currentIndex: 0)),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbDotPagination renders its pages', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbDotPagination(totalPages: 3, currentPage: 1),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbDynamicIsland toggles between states with motion off', (
    tester,
  ) async {
    var expanded = false;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) => SbDynamicIsland(
            isExpanded: expanded,
            collapsedChild: const Text('COLLAPSED'),
            expandedChild: const Text('EXPANDED'),
            onTap: () => setState(() => expanded = !expanded),
          ),
        ),
        disableAnimations: true,
      ),
    );
    expect(find.text('COLLAPSED'), findsWidgets);
    await tester.tap(find.byType(SbDynamicIsland));
    await tester.pump();
    expect(find.text('EXPANDED'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbElasticBounceButton fires onPressed and respects enabled', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbElasticBounceButton(
          semanticLabel: 'Confirm',
          onPressed: () => taps++,
          child: const Text('CONFIRM'),
        ),
      ),
    );
    await tester.tap(find.text('CONFIRM'));
    await tester.pumpAndSettle();
    expect(taps, 1);

    await tester.pumpWidget(
      _host(
        SbElasticBounceButton(
          enabled: false,
          onPressed: () => taps++,
          child: const Text('CONFIRM'),
        ),
      ),
    );
    await tester.tap(find.text('CONFIRM'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('SbExpandingFab expands and fires item actions', (tester) async {
    var tapped = 0;
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 300,
          height: 400,
          child: SbExpandingFab(
          items: [
            SbExpandingFabItem(
              icon: Icons.share,
              label: 'Share',
              onTap: () => tapped++,
            ),
            SbExpandingFabItem(
              icon: Icons.delete,
              label: 'Delete',
              onTap: () {},
            ),
          ],
        ),
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    // Items are icon buttons with semantic labels (no visible text).
    expect(find.byIcon(Icons.share), findsOneWidget);
    await tester.tap(find.byIcon(Icons.share));
    await tester.pumpAndSettle();
    expect(tapped, 1);
    expect(tester.takeException(), isNull);
  });
}
