import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_magnetic_dock.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(800, 600),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

Widget _dock({ValueChanged<int>? onTap}) => SbMagneticDock(
  icons: const [Icons.home, Icons.search, Icons.settings],
  onIconTapped: onTap ?? (_) {},
  baseSize: 40,
  magnifiedSize: 80,
);

void main() {
  testWidgets('SbMagneticDock labels icons and reports taps', (tester) async {
    final semantics = tester.ensureSemantics();
    final taps = <int>[];
    await tester.pumpWidget(_host(_dock(onTap: taps.add)));
    expect(find.bySemanticsLabel('Dock item 1'), findsOneWidget);
    expect(find.bySemanticsLabel('Dock item 3'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.search));
    await tester.pump();
    expect(taps, [1]);
    semantics.dispose();
  });

  testWidgets('SbMagneticDock magnifies the icon near the pointer', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_dock()));
    final icon = find.ancestor(
      of: find.byIcon(Icons.search),
      matching: find.byType(AnimatedContainer),
    );
    final before = tester.getSize(icon);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(SbMagneticDock)),
    );
    await gesture.moveBy(const Offset(20, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(5, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final after = tester.getSize(icon);
    expect(after.width, greaterThan(before.width));
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('SbMagneticDock removes transitions with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_dock(), disableAnimations: true));
    final containers = tester.widgetList<AnimatedContainer>(
      find.descendant(
        of: find.byType(SbMagneticDock),
        matching: find.byType(AnimatedContainer),
      ),
    );
    expect(containers, isNotEmpty);
    expect(containers.every((c) => c.duration == Duration.zero), isTrue);
  });

  testWidgets('SbMagneticDock sanitizes invalid sizes and influence radius', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbMagneticDock(
          icons: const [Icons.home, Icons.search],
          onIconTapped: (_) {},
          baseSize: double.nan,
          magnifiedSize: double.infinity,
          influenceRadius: 0,
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(SbMagneticDock)),
    );
    await gesture.moveBy(const Offset(20, 0));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
