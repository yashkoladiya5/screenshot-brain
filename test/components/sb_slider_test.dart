import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_slider.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbSlider clamps a value above the maximum', (tester) async {
    await tester.pumpWidget(
      _host(SbSlider(value: 9, min: 0, max: 1, onChanged: (_) {})),
    );
    expect(tester.takeException(), isNull);
    expect(tester.widget<Slider>(find.byType(Slider)).value, 1);
  });

  testWidgets('SbSlider tolerates a reversed range', (tester) async {
    await tester.pumpWidget(
      _host(SbSlider(value: 0.5, min: 1, max: 0, onChanged: (_) {})),
    );
    expect(tester.takeException(), isNull);
    final slider = tester.widget<Slider>(find.byType(Slider));
    expect(slider.min, 0);
    expect(slider.max, 1);
  });

  testWidgets('SbSlider drops a non-positive division count', (tester) async {
    await tester.pumpWidget(
      _host(SbSlider(value: 0.5, divisions: 0, onChanged: (_) {})),
    );
    expect(tester.takeException(), isNull);
    expect(tester.widget<Slider>(find.byType(Slider)).divisions, isNull);
  });

  testWidgets('SbSlider keeps valid values and labels untouched', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbSlider(
          value: 0.25,
          min: 0,
          max: 1,
          divisions: 4,
          label: '25%',
          semanticLabel: 'Opacity',
          onChanged: (_) {},
        ),
      ),
    );
    final slider = tester.widget<Slider>(find.byType(Slider));
    expect(slider.value, 0.25);
    expect(slider.divisions, 4);
    expect(find.bySemanticsLabel('Opacity'), findsOneWidget);
  });
}
