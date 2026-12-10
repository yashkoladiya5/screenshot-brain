import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_input_field.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(
    body: Padding(padding: const EdgeInsets.all(16), child: child),
  ),
);

void main() {
  testWidgets('SbInputField respects enabled and helper line limits', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbInputField(
          label: 'Email',
          helperText: 'We never share this',
          helperTextMaxLines: 3,
          enabled: false,
        ),
      ),
    );
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.enabled, isFalse);
    expect(field.decoration!.helperMaxLines, 3);
  });

  testWidgets('SbInputField exposes a custom semantic label', (tester) async {
    await tester.pumpWidget(
      _host(const SbInputField(label: 'Email', semanticLabel: 'Account email')),
    );
    expect(find.bySemanticsLabel(RegExp('Account email')), findsOneWidget);
  });

  testWidgets('SbInputField shows the required marker', (tester) async {
    await tester.pumpWidget(
      _host(const SbInputField(label: 'Email', isRequired: true)),
    );
    expect(find.text(' *'), findsOneWidget);
  });
}
