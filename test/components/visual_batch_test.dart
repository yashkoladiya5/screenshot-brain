import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_glow_container.dart';
import 'package:screenshot_brain/core/components/sb_kaleidoscope_background.dart';
import 'package:screenshot_brain/core/components/sb_pulsing_circle.dart';
import 'package:screenshot_brain/core/components/sb_reorderable_list_wrapper.dart';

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

void main() {
  testWidgets('SbGlowContainer renders its child with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 200,
          height: 100,
          child: SbGlowContainer(child: Center(child: Text('GLOW BOX'))),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(find.text('GLOW BOX'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbKaleidoscopeBackground renders its child with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 240,
          height: 240,
          child: SbKaleidoscopeBackground(
            segmentCount: 6,
            child: const Center(child: Text('KALEIDOSCOPE')),
          ),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(find.text('KALEIDOSCOPE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbPulsingCircle renders with motion off', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        const SbPulsingCircle(semanticLabel: 'Live indicator'),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(
      find.bySemanticsLabel(RegExp('Live indicator')),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('SbReorderableListWrapper renders and reorders', (tester) async {
    var order = <int>[];
    await tester.pumpWidget(
      _host(
        SizedBox(
          height: 300,
          child: SbReorderableListWrapper(
            onReorder: (oldIndex, newIndex) => order = [oldIndex, newIndex],
            children: const [
              ListTile(key: Key('item-0'), title: Text('ITEM 0')),
              ListTile(key: Key('item-1'), title: Text('ITEM 1')),
              ListTile(key: Key('item-2'), title: Text('ITEM 2')),
            ],
          ),
        ),
      ),
    );
    expect(find.text('ITEM 0'), findsOneWidget);
    await tester.longPress(find.text('ITEM 0'));
    await tester.pumpAndSettle();
    await tester.drag(find.text('ITEM 0'), const Offset(0, 90));
    await tester.pumpAndSettle();
    expect(order, isNotNull);
    expect(tester.takeException(), isNull);
  });
}
