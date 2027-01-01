import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_fluid_slider.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for the fluid slider: reduced-motion drags, empty value range
/// and springing thumb when motion is allowed.
void main() {
  testWidgets('SbFluidSlider reports drags with motion off', (tester) async {
    final values = <double>[];
    await tester.pumpWidget(
      _host(
        SbFluidSlider(value: 0.5, onChanged: values.add),
        disableAnimations: true,
      ),
    );
    await tester.drag(find.byType(SbFluidSlider), const Offset(40, 10));
    await tester.pumpAndSettle();
    expect(values, isNotEmpty);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbFluidSlider tolerates an empty value range', (tester) async {
    final values = <double>[];
    await tester.pumpWidget(
      _host(
        SbFluidSlider(value: 1, min: 1, max: 1, onChanged: values.add),
        disableAnimations: true,
      ),
    );
    await tester.drag(find.byType(SbFluidSlider), const Offset(40, 0));
    await tester.pumpAndSettle();
    expect(values, isEmpty);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbFluidSlider springs its thumb back when motion is allowed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbFluidSlider(value: 0.5, onChanged: (_) {}),
        disableAnimations: false,
      ),
    );
    await tester.drag(find.byType(SbFluidSlider), const Offset(40, 20));
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
