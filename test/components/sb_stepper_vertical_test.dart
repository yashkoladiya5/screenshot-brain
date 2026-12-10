import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_stepper_vertical.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbStepperVertical renders every step', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbStepperVertical(
          steps: ['Account', 'Payment', 'Review'],
          currentStep: 1,
        ),
      ),
    );
    expect(find.text('Account'), findsOneWidget);
    expect(find.text('Payment'), findsOneWidget);
    expect(find.text('Review'), findsOneWidget);
  });

  testWidgets('SbStepperVertical marks completed steps with a check', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbStepperVertical(
          steps: ['Account', 'Payment', 'Review'],
          currentStep: 1,
        ),
      ),
    );
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });

  testWidgets('SbStepperVertical reports tapped steps', (tester) async {
    int? tapped;
    await tester.pumpWidget(
      _host(
        SbStepperVertical(
          steps: const ['Account', 'Payment', 'Review'],
          currentStep: 0,
          onStepTapped: (index) => tapped = index,
        ),
      ),
    );
    await tester.tap(find.text('2'));
    expect(tapped, 1);
  });

  testWidgets('SbStepperVertical is inert without a tap callback', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbStepperVertical(
          steps: ['Account', 'Payment'],
          currentStep: 0,
        ),
      ),
    );
    await tester.tap(find.text('2'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbStepperVertical handles an empty step list', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbStepperVertical(steps: [], currentStep: 0),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbStepperVertical exposes step semantics', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbStepperVertical(
          steps: ['Account', 'Payment', 'Review'],
          currentStep: 1,
        ),
      ),
    );
    expect(
      find.bySemanticsLabel('Step 2 of 3: Payment'),
      findsOneWidget,
    );
  });

  testWidgets('SbStepperVertical clamps an out-of-range current step', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbStepperVertical(
          steps: ['Account', 'Payment', 'Review'],
          currentStep: 99,
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final node = tester.getSemantics(
      find.bySemanticsLabel('Step 3 of 3: Review'),
    );
    expect(node.hasFlag(SemanticsFlag.isSelected), isTrue);
  });
}
