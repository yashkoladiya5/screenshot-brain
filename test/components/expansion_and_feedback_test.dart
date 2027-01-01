import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_expansion_tile.dart';
import 'package:screenshot_brain/core/components/sb_radio_list_item.dart';
import 'package:screenshot_brain/core/components/sb_snackbar.dart';
import 'package:screenshot_brain/core/components/sb_stepper.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

/// Widget tests for expansion and feedback widgets: expansion tile, radio list
/// item, snackbar (including missing messenger) and stepper.
void main() {
  testWidgets('SbExpansionTile expands and collapses', (tester) async {
    var expanded = <bool>[];
    await tester.pumpWidget(
      _host(
        SbExpansionTile(
          title: 'Advanced',
          subtitle: 'More options',
          onExpansionChanged: expanded.add,
          children: const [Text('CHILD ROW')],
        ),
      ),
    );
    // AnimatedCrossFade keeps the collapsed child in the tree but not
    // hit-testable/painted; assert on the crossfade state instead.
    AnimatedCrossFade crossFade() =>
        tester.widget<AnimatedCrossFade>(find.byType(AnimatedCrossFade));
    expect(crossFade().crossFadeState, CrossFadeState.showFirst);
    await tester.tap(find.text('Advanced'));
    await tester.pumpAndSettle();
    expect(crossFade().crossFadeState, CrossFadeState.showSecond);
    expect(expanded, [true]);
  });

  testWidgets('SbExpansionTile honours initiallyExpanded', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbExpansionTile(
          title: 'Open by default',
          initiallyExpanded: true,
          children: [Text('VISIBLE CHILD')],
        ),
      ),
    );
    expect(find.text('VISIBLE CHILD'), findsOneWidget);
  });

  testWidgets('SbRadioListItem reports selection', (tester) async {
    String? selected;
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 320,
          child: SbRadioListItem<String>(
            title: 'Food',
            value: 'food',
            groupValue: 'travel',
            onChanged: (value) => selected = value,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Food'));
    expect(selected, 'food');
  });

  testWidgets('SbRadioListItem ignores taps while disabled', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 320,
          child: SbRadioListItem<String>(
            title: 'Locked',
            value: 'x',
            groupValue: 'y',
            enabled: false,
            onChanged: (_) => calls++,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Locked'));
    expect(calls, 0);
  });

  testWidgets('SbSnackbar shows a message and runs its action', (tester) async {
    var actioned = 0;
    await tester.pumpWidget(
      _host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => SbSnackbar.show(
              context,
              message: 'Expense deleted',
              actionLabel: 'Undo',
              onAction: () => actioned++,
            ),
            child: const Text('SHOW'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('SHOW'));
    await tester.pump();
    // Let the snackbar finish sliding in so its action is hittable.
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Expense deleted'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    expect(actioned, 1);
    await tester.pumpAndSettle();
  });

  testWidgets('SbSnackbar is a no-op without a ScaffoldMessenger', (
    tester,
  ) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Builder(
          builder: (context) {
            // Must not throw when no messenger is in scope.
            SbSnackbar.show(context, message: 'Nowhere');
            return const SizedBox();
          },
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbStepper renders the right number of steps', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbStepper(
          totalSteps: 4,
          currentStep: 1,
          stepLabels: ['A', 'B', 'C', 'D'],
        ),
      ),
    );
    expect(find.text('A'), findsOneWidget);
    expect(find.text('D'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
