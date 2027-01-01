import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_radial_menu.dart';
import 'package:screenshot_brain/core/components/sb_bottom_sheet_selector.dart';
import 'package:screenshot_brain/core/components/sb_bouncing_icon.dart';
import 'package:screenshot_brain/core/components/sb_bouncing_jelly_menu.dart';
import 'package:screenshot_brain/core/components/sb_bouncing_scroll_physics.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for motion widgets: bouncing icon, bottom sheet selector, jelly
/// menu, radial menu and spring physics.
void main() {
  testWidgets('SbBouncingIcon renders and settles with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbBouncingIcon(icon: Icons.star, semanticLabel: 'Favourite'),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(find.byIcon(Icons.star), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbBouncingIcon tolerates degenerate dimensions', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbBouncingIcon(
          icon: Icons.star,
          size: double.nan,
          bounceHeight: -4,
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbBottomSheetSelector reports the tapped option', (
    tester,
  ) async {
    String? selected;
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 320,
          child: SbBottomSheetSelector<String>(
            title: 'Pick one',
            selectedValue: 'a',
            onSelected: (value) => selected = value,
            options: const [
              SbBottomSheetOption(label: 'Alpha', value: 'a'),
              SbBottomSheetOption(label: 'Beta', value: 'b'),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Beta'));
    expect(selected, 'b');
  });

  testWidgets('SbBottomSheetSelector shows its empty label', (tester) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 320,
          child: SbBottomSheetSelector<String>(
            title: 'Pick one',
            onSelected: (_) {},
            options: const [],
          ),
        ),
      ),
    );
    expect(find.text('No options available'), findsOneWidget);
  });

  testWidgets('SbBouncingJellyMenu selects an item', (tester) async {
    var selected = -1;
    await tester.pumpWidget(
      _host(
        SbBouncingJellyMenu(
          icons: const [Icons.home, Icons.search, Icons.settings],
          semanticLabels: const ['Home', 'Search', 'Settings'],
          onItemSelected: (index) => selected = index,
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    expect(selected, 1);
  });

  testWidgets('SbAnimatedRadialMenu opens on its main button', (tester) async {
    await tester.pumpWidget(
      _host(
        SbAnimatedRadialMenu(
          items: [
            SbRadialMenuItem(icon: Icons.share, onTap: () {}),
            SbRadialMenuItem(icon: Icons.delete, onTap: () {}),
          ],
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.share), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('SbBouncingScrollPhysics preserves custom spring constants', () {
    const physics = SbBouncingScrollPhysics(
      springStiffness: 300,
      springDamping: 20,
      mass: 0.8,
    );
    final applied = physics.applyTo(const BouncingScrollPhysics());
    expect(applied, isA<SbBouncingScrollPhysics>());
    final typed = applied;
    expect(typed.springStiffness, 300);
    expect(typed.springDamping, 20);
    expect(typed.mass, 0.8);
  });
}
