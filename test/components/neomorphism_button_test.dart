import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_neomorphism_button.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

/// Widget tests for the neomorphism button: single tap callback, button
/// semantics and non-finite geometry.
void main() {
  testWidgets('SbNeomorphismButton fires onPressed once per tap', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbNeomorphismButton(
          onPressed: () => taps++,
          child: const Icon(Icons.add),
        ),
      ),
    );
    await tester.tap(find.byType(SbNeomorphismButton));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('SbNeomorphismButton is announced as a button', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        SbNeomorphismButton(
          onPressed: () {},
          child: const Icon(Icons.add),
        ),
      ),
    );
    expect(find.bySemanticsLabel(RegExp('Button')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('SbNeomorphismButton tolerates non-finite geometry', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbNeomorphismButton(
          size: double.nan,
          depth: double.infinity,
          borderRadius: double.nan,
          onPressed: () {},
          child: const Icon(Icons.add),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
