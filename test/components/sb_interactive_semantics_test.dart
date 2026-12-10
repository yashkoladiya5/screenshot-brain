import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_action_card.dart';
import 'package:screenshot_brain/core/components/sb_list_item.dart';
import 'package:screenshot_brain/core/components/sb_sliding_segmented_control.dart';
import 'package:screenshot_brain/core/components/sb_stepper_horizontal.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbStepperHorizontal renders nothing for an empty step list', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbStepperHorizontal(steps: [], currentStep: 0)),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(SbStepperHorizontal), findsOneWidget);
  });

  testWidgets('SbStepperHorizontal clamps an out-of-range current step', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbStepperHorizontal(steps: ['One', 'Two'], currentStep: 99),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Two'), findsOneWidget);
  });

  testWidgets('SbSlidingSegmentedControl tolerates empty segments', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbSlidingSegmentedControl(
          segments: const [],
          onValueChanged: (_) {},
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbSlidingSegmentedControl clamps an out-of-range initial index', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbSlidingSegmentedControl(
          segments: const ['One', 'Two'],
          initialIndex: 99,
          onValueChanged: (_) {},
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Two'), findsOneWidget);
  });

  testWidgets('SbListItem exposes its title and subtitle as one label', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbListItem(
          title: 'Row title',
          subtitle: 'Row subtitle',
          onTap: () {},
        ),
      ),
    );
    expect(find.bySemanticsLabel('Row title. Row subtitle'), findsOneWidget);
  });

  testWidgets('SbActionCard exposes its title and description as one label', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbActionCard(
          title: 'Action title',
          description: 'Action description',
          icon: Icons.settings,
          onTap: () {},
        ),
      ),
    );
    expect(
      find.bySemanticsLabel('Action title. Action description'),
      findsOneWidget,
    );
  });
}
