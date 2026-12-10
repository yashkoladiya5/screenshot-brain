import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_liquid_slider.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbLiquidSlider reports drag updates', (tester) async {
    final values = <double>[];
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 300,
          child: SbLiquidSlider(value: 0.5, onChanged: values.add),
        ),
      ),
    );
    await tester.drag(find.byType(SbLiquidSlider), const Offset(60, 0));
    await tester.pump();
    expect(values, isNotEmpty);
    expect(values.last, greaterThan(0.5));
    expect(values.last, lessThanOrEqualTo(1.0));
  });

  testWidgets('SbLiquidSlider exposes its value to semantics', (tester) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 300,
          child: SbLiquidSlider(value: 0.5, onChanged: (_) {}),
        ),
      ),
    );
    final node = tester.getSemantics(find.byType(SbLiquidSlider));
    expect(node.value, '50%');
  });

  testWidgets('SbLiquidSlider increases and decreases by ten percent', (
    tester,
  ) async {
    final values = <double>[];
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 300,
          child: SbLiquidSlider(value: 0.5, onChanged: values.add),
        ),
      ),
    );
    tester.semantics.performAction(
      find.semantics.byLabel('Slider'),
      SemanticsAction.increase,
    );
    await tester.pump();
    tester.semantics.performAction(
      find.semantics.byLabel('Slider'),
      SemanticsAction.decrease,
    );
    await tester.pump();
    expect(values[0], closeTo(0.6, 1e-9));
    expect(values[1], closeTo(0.4, 1e-9));
  });

  testWidgets('SbLiquidSlider disables actions at the bounds', (tester) async {
    final values = <double>[];
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 300,
          child: SbLiquidSlider(value: 1.0, onChanged: values.add),
        ),
      ),
    );
    final node = find.semantics.byLabel('Slider').evaluate().single;
    expect(
      node.getSemanticsData().hasAction(SemanticsAction.increase),
      isFalse,
    );
    expect(values, isEmpty);
  });
}
