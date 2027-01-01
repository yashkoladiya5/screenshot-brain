import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_date_picker_button.dart';
import 'package:screenshot_brain/core/components/sb_empty_list.dart';
import 'package:screenshot_brain/core/components/sb_error_view.dart';
import 'package:screenshot_brain/core/components/sb_file_picker_button.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: SizedBox(width: 320, child: SingleChildScrollView(child: child)),
    ),
  ),
);

/// Widget tests for picker and state widgets: date picker button, empty list,
/// error view retry and file picker upload progress.
void main() {
  testWidgets('SbDatePickerButton shows its placeholder', (tester) async {
    await tester.pumpWidget(
      _host(
        SbDatePickerButton(
          selectedDate: null,
          onDateSelected: (_) {},
        ),
      ),
    );
    expect(find.text('Select Date'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbDatePickerButton shows the chosen date', (tester) async {
    await tester.pumpWidget(
      _host(
        SbDatePickerButton(
          selectedDate: DateTime(2026, 3, 14),
          onDateSelected: (_) {},
        ),
      ),
    );
    expect(find.textContaining('2026'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbEmptyList shows copy and fires its action', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbEmptyList(
          title: 'No screenshots',
          message: 'Scan your gallery to get started.',
          icon: Icons.photo_library_outlined,
          action: TextButton(
            onPressed: () => taps++,
            child: const Text('Scan now'),
          ),
        ),
      ),
    );
    expect(find.text('No screenshots'), findsOneWidget);
    expect(find.text('Scan your gallery to get started.'), findsOneWidget);
    await tester.tap(find.text('Scan now'));
    expect(taps, 1);
  });

  testWidgets('SbErrorView retries and is announced', (tester) async {
    final semantics = tester.ensureSemantics();
    var retries = 0;
    await tester.pumpWidget(
      _host(
        SbErrorView(
          semanticsLabel: 'Loading failed',
          onRetry: () => retries++,
        ),
      ),
    );
    expect(find.text('Something went wrong'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Loading failed')),
      findsOneWidget,
    );
    await tester.tap(find.text('Try Again'));
    expect(retries, 1);
    semantics.dispose();
  });

  testWidgets('SbFilePickerButton fires onTap and shows upload progress', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbFilePickerButton(onTap: () => taps++),
      ),
    );
    expect(find.text('Select a file'), findsOneWidget);
    await tester.tap(find.text('Select a file'));
    expect(taps, 1);

    await tester.pumpWidget(
      _host(
        SbFilePickerButton(
          isUploading: true,
          uploadProgress: 0.5,
          onTap: () => taps++,
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
