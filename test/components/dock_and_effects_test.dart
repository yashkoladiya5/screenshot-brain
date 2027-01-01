import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_bouncing_dock.dart';
import 'package:screenshot_brain/core/components/sb_cyber_button.dart';
import 'package:screenshot_brain/core/components/sb_double_spring_tilt.dart';
import 'package:screenshot_brain/core/components/sb_interactive_grid.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for dock and effect widgets: bouncing dock taps, cyber
/// button, double spring tilt drag and interactive grid visibility.
void main() {
  testWidgets('SbBouncingDock reports item taps and labels them', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final taps = <String>[];
    await tester.pumpWidget(
      _host(
        SbBouncingDock(
          items: [
            SbBouncingDockItem(
              icon: Icons.home,
              label: 'Home',
              onTap: () => taps.add('home'),
            ),
            SbBouncingDockItem(
              icon: Icons.settings,
              label: 'Settings',
              onTap: () => taps.add('settings'),
            ),
          ],
        ),
      ),
    );
    expect(find.bySemanticsLabel(RegExp('Home')), findsOneWidget);
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pump();
    expect(taps, ['settings']);
    semantics.dispose();
  });

  testWidgets('SbCyberButton fires onPressed and is announced', (tester) async {
    final semantics = tester.ensureSemantics();
    var presses = 0;
    await tester.pumpWidget(
      _host(
        SbCyberButton(
          text: 'Engage',
          onPressed: () => presses++,
        ),
      ),
    );
    expect(find.bySemanticsLabel(RegExp('Engage')), findsOneWidget);
    await tester.tap(find.text('ENGAGE'));
    // The scan line repeats forever, so settle a fixed window instead.
    await tester.pump(const Duration(milliseconds: 200));
    expect(presses, 1);
    semantics.dispose();
  });

  testWidgets('SbCyberButton skips its scan animation with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbCyberButton(text: 'Idle', onPressed: () {}),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbDoubleSpringTilt drags and settles without exceptions', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbDoubleSpringTilt(
          child: SizedBox(width: 200, height: 200, child: Text('TILT ME')),
        ),
      ),
    );
    await tester.drag(find.text('TILT ME'), const Offset(60, 40));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbInteractiveGrid keeps the child visible', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbInteractiveGrid(
          width: 300,
          height: 300,
          child: Center(child: Text('GRID CONTENT')),
        ),
      ),
    );
    expect(find.text('GRID CONTENT'), findsOneWidget);
    await tester.drag(
      find.byType(SbInteractiveGrid),
      const Offset(30, 30),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
