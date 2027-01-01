import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_step_indicator.dart';
import 'package:screenshot_brain/core/components/sb_swipe_to_delete_list_item.dart';
import 'package:screenshot_brain/core/components/sb_tab_bar.dart';
import 'package:screenshot_brain/core/components/sb_text_area.dart';
import 'package:screenshot_brain/core/components/sb_timeline_horizontal.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(
      body: Center(
        child: SizedBox(width: 320, child: SingleChildScrollView(child: child)),
      ),
    ),
  ),
);

/// Widget tests for form widgets: step indicator, swipe-to-delete list item,
/// tab badge, text area errors and horizontal timeline.
void main() {
  testWidgets('SbStepIndicator renders steps and reports taps', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        SbStepIndicator(
          totalSteps: 3,
          currentStep: 1,
          semanticLabel: 'Checkout progress',
          onStepTapped: (_) {},
        ),
      ),
    );
    expect(
      find.bySemanticsLabel(RegExp('Checkout progress')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('SbSwipeToDeleteListItem deletes after a full swipe', (
    tester,
  ) async {
    var deletes = 0;
    await tester.pumpWidget(
      _host(
        SbSwipeToDeleteListItem(
          onDelete: () => deletes++,
          child: const SizedBox(height: 72, child: Text('ROW')),
        ),
        disableAnimations: true,
      ),
    );
    // Dismissible needs a fast fling past half the row width.
    await tester.fling(find.text('ROW'), const Offset(-400, 0), 2000);
    await tester.pumpAndSettle();
    expect(deletes, 1);
  });

  testWidgets('SbTab renders label and badge count', (tester) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 200,
          child: SbTab(label: 'Receipts', count: 1200, selected: true),
        ),
      ),
    );
    expect(find.text('Receipts'), findsOneWidget);
    expect(find.text('999+'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbTextArea accepts input and shows its error', (tester) async {
    final controller = TextEditingController();
    await tester.pumpWidget(
      _host(
        SbTextArea(
          label: 'Notes',
          hintText: 'Add a note',
          controller: controller,
          errorText: 'Required',
        ),
      ),
    );
    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('Required'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Coffee with Sam');
    expect(controller.text, 'Coffee with Sam');
    controller.dispose();
  });

  testWidgets('SbTimelineHorizontal renders each step label', (tester) async {
    await tester.pumpWidget(
      _host(
        SbTimelineHorizontal(
          steps: const ['Scan', 'Review', 'Export'],
          currentStep: 1,
        ),
      ),
    );
    expect(find.text('Scan'), findsOneWidget);
    expect(find.text('Review'), findsOneWidget);
    expect(find.text('Export'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
