import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_checkbox_list_item.dart';
import 'package:screenshot_brain/core/components/sb_radio_list_item.dart';
import 'package:screenshot_brain/core/components/sb_segmented_control.dart';
import 'package:screenshot_brain/core/components/sb_toast_message.dart';

// Hosts deliberately avoid imposing a fixed width: these components used to
// assert with "RenderFlex children have non-zero flex but incoming width
// constraints are unbounded" when laid out inside a shrink-wrapped parent.
Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

/// Layout tests for list item widgets inside unbounded parents: radio/checkbox
/// list items, segmented control and toast message.
void main() {
  testWidgets('SbRadioListItem lays out inside an unbounded parent', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbRadioListItem<String>(
          title: 'Food',
          value: 'food',
          groupValue: 'food',
          onChanged: (_) {},
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Food'), findsOneWidget);
  });

  testWidgets('SbCheckboxListItem lays out inside an unbounded parent', (
    tester,
  ) async {
    var checked = false;
    await tester.pumpWidget(
      _host(
        SbCheckboxListItem(
          title: 'Select all',
          value: checked,
          onChanged: (next) => checked = next ?? false,
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Select all'));
    expect(checked, isTrue);
  });

  testWidgets('SbSegmentedControl lays out inside an unbounded parent', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbSegmentedControl(
          segments: const ['A', 'B', 'C'],
          selectedIndex: 0,
          onSegmentChanged: (_) {},
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbToastMessage lays out and closes inside an unbounded parent', (
    tester,
  ) async {
    var closed = 0;
    await tester.pumpWidget(
      _host(
        SbToastMessage(
          message: 'Saved to expenses',
          onClose: () => closed++,
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Saved to expenses'), findsOneWidget);
    await tester.tap(find.byTooltip('Dismiss'));
    expect(closed, 1);
  });
}
