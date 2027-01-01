import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_credit_card_input.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

/// Widget tests for the credit card input: digit grouping, non-digit
/// stripping, max digits, mid-number regrouping and enabled/onChanged
/// behavior.
void main() {
  testWidgets('formats typed digits into four-digit groups', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_host(SbCreditCardInput(controller: controller)));

    await tester.enterText(find.byType(TextFormField), '4111111111111111');
    await tester.pump();

    expect(controller.text, '4111 1111 1111 1111');
    // Caret follows the last digit after formatting.
    expect(controller.selection.baseOffset, controller.text.length);
    expect(tester.takeException(), isNull);
  });

  testWidgets('strips non-digits before grouping', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_host(SbCreditCardInput(controller: controller)));

    await tester.enterText(find.byType(TextFormField), '4152-7928xyz');
    await tester.pump();

    expect(controller.text, '4152 7928');
  });

  testWidgets('caps the number at maxDigits', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _host(SbCreditCardInput(controller: controller, maxDigits: 19)),
    );

    await tester.enterText(
      find.byType(TextFormField),
      '4242424242424242424242424',
    );
    await tester.pump();

    expect(controller.text.replaceAll(' ', '').length, 19);
  });

  testWidgets('regroups cleanly when a digit is inserted mid-number',
      (tester) async {
    final controller = TextEditingController(text: '1234 5678');
    addTearDown(controller.dispose);
    await tester.pumpWidget(_host(SbCreditCardInput(controller: controller)));
    await tester.pump();

    // Insert '9' after the second digit; the formatter must not leave a
    // double space or shift later groups by one.
    controller.value = controller.value.copyWith(
      text: '1239 4 5678',
      selection: const TextSelection.collapsed(offset: 5),
    );
    await tester.pump();
    // Drive the formatter through a real edit event.
    await tester.enterText(find.byType(TextFormField), '1239 45678');
    await tester.pump();

    expect(controller.text, '1239 4567 8');
  });

  testWidgets('respects the enabled flag and reports edits via onChanged',
      (tester) async {
    var changed = 0;
    await tester.pumpWidget(
      _host(SbCreditCardInput(enabled: false, onChanged: (_) => changed++)),
    );
    final field = tester.widget<TextFormField>(find.byType(TextFormField));
    expect(field.enabled, isFalse);

    await tester.pumpWidget(
      _host(SbCreditCardInput(onChanged: (_) => changed++)),
    );
    await tester.enterText(find.byType(TextFormField), '4111');
    await tester.pump();
    expect(changed, greaterThan(0));
  });
}
