import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_3d_button.dart';
import 'package:screenshot_brain/core/components/sb_accordion.dart';
import 'package:screenshot_brain/core/components/sb_animated_border.dart';
import 'package:screenshot_brain/core/components/sb_bouncing_button.dart';
import 'package:screenshot_brain/core/components/sb_bouncy_checkbox.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(360, 640),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(
      body: Center(
        child: SizedBox(
          width: 320,
          child: SingleChildScrollView(child: child),
        ),
      ),
    ),
  ),
);

/// Widget tests for button widgets: accordion state, 3d button press,
/// animated border, bouncing button and bouncy checkbox.
void main() {
  testWidgets('SbAccordion expands on tap and reports state', (tester) async {
    final states = <bool>[];
    await tester.pumpWidget(
      _host(
        SbAccordion(
          title: 'Details',
          subtitle: 'Tap to expand',
          onExpansionChanged: states.add,
          child: const Text('BODY'),
        ),
      ),
    );
    expect(find.text('Details'), findsOneWidget);
    await tester.tap(find.text('Details'));
    await tester.pumpAndSettle();
    expect(states, [true]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sb3dButton fires onPressed', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        Sb3dButton(
          color: Colors.indigo,
          shadowColor: Colors.black26,
          onPressed: () => taps++,
          child: const Text('PRESS'),
        ),
      ),
    );
    await tester.tap(find.text('PRESS'));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('SbAnimatedBorder renders its child', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedBorder(child: Text('BORDERED')),
      ),
    );
    expect(find.text('BORDERED'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbBouncingButton respects enabled and fires taps', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbBouncingButton(
          enableHaptics: false,
          onPressed: () => taps++,
          child: const Text('BOUNCE'),
        ),
      ),
    );
    await tester.tap(find.text('BOUNCE'));
    await tester.pumpAndSettle();
    expect(taps, 1);

    await tester.pumpWidget(
      _host(
        SbBouncingButton(
          enableHaptics: false,
          enabled: false,
          onPressed: () => taps++,
          child: const Text('BOUNCE'),
        ),
      ),
    );
    await tester.tap(find.text('BOUNCE'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('SbBouncyCheckbox toggles and is announced', (tester) async {
    final semantics = tester.ensureSemantics();
    var value = false;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) => SbBouncyCheckbox(
            value: value,
            semanticLabel: 'Accept terms',
            onChanged: (next) => setState(() => value = next),
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel(RegExp('Accept terms')), findsOneWidget);
    await tester.tap(find.byType(SbBouncyCheckbox));
    await tester.pumpAndSettle();
    expect(value, isTrue);
    semantics.dispose();
  });
}
