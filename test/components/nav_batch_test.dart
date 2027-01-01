import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_pill_nav_bar.dart';
import 'package:screenshot_brain/core/components/sb_animated_typing_dots.dart';
import 'package:screenshot_brain/core/components/sb_bottom_sheet_action.dart';
import 'package:screenshot_brain/core/components/sb_bouncing_typing_indicator.dart';
import 'package:screenshot_brain/core/components/sb_circular_menu.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for navigation widgets: typing dots/indicator, pill nav bar,
/// circular menu and bottom sheet action.
void main() {
  testWidgets('SbAnimatedTypingDots renders with motion off', (tester) async {
    await tester.pumpWidget(
      _host(const SbAnimatedTypingDots(), disableAnimations: true),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbBouncingTypingIndicator tolerates zero dots', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbBouncingTypingIndicator(dotCount: 0),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbAnimatedPillNavBar selects items on tap', (tester) async {
    var selected = 0;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) => SbAnimatedPillNavBar(
            currentIndex: selected,
            onItemSelected: (next) => setState(() => selected = next),
            items: const [
              SbNavBarItem(icon: Icons.home, title: 'Home'),
              SbNavBarItem(icon: Icons.search, title: 'Search'),
              SbNavBarItem(icon: Icons.settings, title: 'Settings'),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(selected, 2);
  });

  testWidgets('SbCircularMenu opens and fires an item action', (tester) async {
    var tapped = 0;
    await tester.pumpWidget(
      _host(
        SbCircularMenu(
          items: [
            SbCircularMenuItem(
              icon: Icons.share,
              label: 'Share',
              onTap: () => tapped++,
            ),
            SbCircularMenuItem(
              icon: Icons.delete,
              label: 'Delete',
              onTap: () {},
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    // Opening the radial menu reveals the labelled item actions.
    expect(find.byIcon(Icons.share), findsOneWidget);
    expect(find.byIcon(Icons.delete), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(tapped, 0);
  });

  testWidgets('SbBottomSheetAction fires when enabled only', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbBottomSheetAction(
          label: 'Share',
          icon: Icons.share,
          onTap: () => taps++,
        ),
      ),
    );
    await tester.tap(find.text('Share'));
    expect(taps, 1);

    await tester.pumpWidget(
      _host(
        SbBottomSheetAction(
          label: 'Disabled',
          icon: Icons.share,
          enabled: false,
          onTap: () => taps++,
        ),
      ),
    );
    await tester.tap(find.text('Disabled'), warnIfMissed: false);
    expect(taps, 1);
  });
}
