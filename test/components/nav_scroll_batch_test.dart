import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_kinetic_scroll_view.dart';
import 'package:screenshot_brain/core/components/sb_liquid_bottom_nav.dart';
import 'package:screenshot_brain/core/components/sb_liquid_circular_progress.dart';
import 'package:screenshot_brain/core/components/sb_magnifying_glass.dart';
import 'package:screenshot_brain/core/components/sb_menu_item.dart';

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

/// Widget tests for navigation and scroll widgets: kinetic scroll view, liquid
/// bottom nav, liquid progress, magnifying glass and menu item.
void main() {
  testWidgets('SbKineticScrollView renders children and scrolls', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          height: 300,
          child: SbKineticScrollView(
            children: const [
              Text('ROW 1'),
              Text('ROW 2'),
              Text('ROW 3'),
            ],
          ),
        ),
      ),
    );
    expect(find.text('ROW 1'), findsOneWidget);
    await tester.fling(find.text('ROW 1'), const Offset(0, -200), 1200);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbLiquidBottomNav selects an icon', (tester) async {
    var selected = 0;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) => SbLiquidBottomNav(
            selectedIndex: selected,
            onItemSelected: (next) => setState(() => selected = next),
            icons: const [Icons.home, Icons.search, Icons.settings],
          ),
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.settings).last);
    await tester.pumpAndSettle();
    expect(selected, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbLiquidCircularProgress renders across values', (tester) async {
    for (final progress in [0.0, 0.5, 1.0]) {
      await tester.pumpWidget(
        _host(
          SbLiquidCircularProgress(progress: progress),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull, reason: 'progress $progress');
    }
  });

  testWidgets('SbMagnifyingGlass renders its child', (tester) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 240,
          height: 240,
          child: SbMagnifyingGlass(child: const Text('ZOOM TARGET')),
        ),
      ),
    );
    expect(find.text('ZOOM TARGET'), findsOneWidget);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbMenuItem fires onTap and hides it when null', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbMenuItem(
          label: 'Export',
          icon: Icons.download,
          onTap: () => taps++,
        ),
      ),
    );
    await tester.tap(find.text('Export'));
    expect(taps, 1);

    await tester.pumpWidget(
      _host(
        const SbMenuItem(label: 'Static', icon: Icons.info),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
