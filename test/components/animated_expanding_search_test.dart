import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_expanding_search.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: disableAnimations,
      ),
      child: Scaffold(body: Center(child: child)),
    ),
  ),
);

double _width(WidgetTester tester) =>
    tester.getSize(find.byType(SbAnimatedExpandingSearch)).width;

/// Widget tests for the animated expanding search field: expand/submit, clear
/// callback, autofocus and reduced-motion behavior.
void main() {
  testWidgets('tap expands the field, text submits through the icon',
      (tester) async {
    final submitted = <String>[];
    await tester.pumpWidget(
      _host(
        SbAnimatedExpandingSearch(
          onSubmitted: submitted.add,
          expandedWidth: 300,
        ),
      ),
    );
    expect(_width(tester), 50);

    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    expect(_width(tester), 300);

    await tester.enterText(find.byType(TextField), 'receipts');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.search));
    await tester.pump();
    expect(submitted, ['receipts']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('clear button empties the field and notifies onChanged',
      (tester) async {
    final changes = <String>[];
    await tester.pumpWidget(
      _host(SbAnimatedExpandingSearch(onChanged: changes.add)),
    );
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'abc');
    await tester.pump();
    expect(find.byIcon(Icons.close), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(changes.last, '');
    expect(_width(tester), 50);
  });

  testWidgets('autofocus expands after the first frame', (tester) async {
    await tester.pumpWidget(
      _host(const SbAnimatedExpandingSearch(autofocus: true)),
    );
    await tester.pumpAndSettle();
    expect(_width(tester), 300);
  });

  testWidgets('reduced motion expands without animating', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedExpandingSearch(),
        disableAnimations: true,
      ),
    );
    await tester.tap(find.byIcon(Icons.search));
    await tester.pump();
    expect(_width(tester), 300);
    expect(tester.takeException(), isNull);
  });
}
