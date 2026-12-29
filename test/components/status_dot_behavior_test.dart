import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_status_dot.dart';

Widget _host(Widget child) =>
    MaterialApp(home: Scaffold(body: Center(child: child)));

void main() {
  testWidgets('SbStatusDot announces the state name', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(const SbStatusDot(state: SbStatusDotState.busy)),
    );
    expect(find.bySemanticsLabel('busy'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('SbStatusDot paints the border only when asked', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbStatusDot(state: SbStatusDotState.online)),
    );
    final withBorder = tester.widget<AnimatedContainer>(
      find.byType(AnimatedContainer),
    );
    expect((withBorder.decoration! as BoxDecoration).border, isNotNull);

    await tester.pumpWidget(
      _host(const SbStatusDot(state: SbStatusDotState.online, showBorder: false)),
    );
    final withoutBorder = tester.widget<AnimatedContainer>(
      find.byType(AnimatedContainer),
    );
    expect((withoutBorder.decoration! as BoxDecoration).border, isNull);
  });

  testWidgets('SbStatusDot tolerates a negative size', (tester) async {
    await tester.pumpWidget(_host(const SbStatusDot(state: SbStatusDotState.away, size: -10)));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbStatusDot tolerates a NaN size', (tester) async {
    // The < 0 guard let NaN through into the dot box (NaN < 0 is false).
    await tester.pumpWidget(
      _host(const SbStatusDot(state: SbStatusDotState.online, size: double.nan)),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}