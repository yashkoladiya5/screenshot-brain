import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_empty_state_image.dart';
import 'package:screenshot_brain/core/components/sb_frosted_glass_tab_bar.dart';
import 'package:screenshot_brain/core/components/sb_glass_app_bar.dart';
import 'package:screenshot_brain/core/components/sb_stepper_horizontal.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: child),
  ),
);

/// Widget tests for app chrome components: empty-state image, glass app bar,
/// frosted tab bar and horizontal stepper edge cases.
void main() {
  testWidgets('SbEmptyStateImage shows title, description and action', (
    tester,
  ) async {
    var tapped = 0;
    await tester.pumpWidget(
      _host(
        SbEmptyStateImage(
          imagePath: '/definitely/missing.png',
          title: 'Nothing here',
          description: 'Scan some screenshots first.',
          action: TextButton(
            onPressed: () => tapped++,
            child: const Text('Scan now'),
          ),
        ),
      ),
    );
    expect(find.text('Nothing here'), findsOneWidget);
    expect(find.text('Scan some screenshots first.'), findsOneWidget);
    await tester.tap(find.text('Scan now'));
    expect(tapped, 1);
    // A missing image file must fall back, not throw.
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbEmptyStateImage clamps a non-finite image height', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbEmptyStateImage(
          imagePath: '/definitely/missing.png',
          title: 'Empty',
          description: '',
          imageHeight: double.nan,
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbGlassAppBar renders its title and actions', (tester) async {
    await tester.pumpWidget(
      _host(
        Scaffold(
          appBar: SbGlassAppBar(
            title: const Text('GLASS TITLE'),
            actions: [
              IconButton(
                tooltip: 'Settings',
                icon: const Icon(Icons.settings),
                onPressed: () {},
              ),
            ],
          ),
          body: const SizedBox(),
        ),
      ),
    );
    expect(find.text('GLASS TITLE'), findsOneWidget);
    expect(find.byIcon(Icons.settings), findsOneWidget);
  });

  testWidgets('SbFrostedGlassTabBar switches tabs', (tester) async {
    var index = 0;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) => Column(
            children: [
              SbFrostedGlassTabBar(
                tabs: const ['One', 'Two', 'Three'],
                selectedIndex: index,
                onTabChanged: (next) => setState(() => index = next),
              ),
              Text('SELECTED $index'),
            ],
          ),
        ),
      ),
    );
    expect(find.text('SELECTED 0'), findsOneWidget);
    await tester.tap(find.text('Two'));
    await tester.pumpAndSettle();
    expect(find.text('SELECTED 1'), findsOneWidget);
  });

  testWidgets('SbStepperHorizontal renders nothing for zero steps', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbStepperHorizontal(steps: [], currentStep: 0)),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbStepperHorizontal clamps an out-of-range current step', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbStepperHorizontal(
          steps: ['One', 'Two'],
          currentStep: 99,
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
