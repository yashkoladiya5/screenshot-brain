import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_search_bar.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbSearchBar renders its hint', (tester) async {
    await tester.pumpWidget(_host(const SbSearchBar(hintText: 'Find things')));
    expect(find.text('Find things'), findsOneWidget);
  });

  testWidgets('SbSearchBar reports typed text', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    String? changed;
    await tester.pumpWidget(
      _host(
        SbSearchBar(
          controller: controller,
          onChanged: (value) => changed = value,
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'invoice');
    expect(changed, 'invoice');
  });

  testWidgets(
    'SbSearchBar clear button empties the field and notifies both callbacks',
    (tester) async {
      final controller = TextEditingController(text: 'invoice');
      addTearDown(controller.dispose);
      final changes = <String>[];
      var clears = 0;
      await tester.pumpWidget(
        _host(
          SbSearchBar(
            controller: controller,
            onChanged: changes.add,
            onClear: () => clears++,
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pump();
      expect(controller.text, isEmpty);
      expect(clears, 1);
      expect(changes, ['']);
    },
  );

  testWidgets('SbSearchBar hides the clear button while empty', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_host(SbSearchBar(controller: controller)));
    expect(find.byTooltip('Clear search'), findsNothing);
  });

  testWidgets('SbSearchBar exposes the filter action when provided', (
    tester,
  ) async {
    var filters = 0;
    await tester.pumpWidget(
      _host(SbSearchBar(onFilterTapped: () => filters++)),
    );
    await tester.tap(find.byTooltip('Filter'));
    expect(filters, 1);
  });

  testWidgets('SbSearchBar reports submitted text', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    String? submitted;
    await tester.pumpWidget(
      _host(
        SbSearchBar(
          controller: controller,
          onSubmitted: (value) => submitted = value,
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'invoice');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    expect(submitted, 'invoice');
  });

  testWidgets('SbSearchBar uses the custom semantics label', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbSearchBar(
          hintText: 'Search...',
          semanticsLabel: 'Search receipts',
        ),
      ),
    );
    expect(find.bySemanticsLabel('Search receipts'), findsOneWidget);
  });
}
