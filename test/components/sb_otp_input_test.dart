import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_otp_input.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbOtpInput reports completion once for a full code', (
    tester,
  ) async {
    final completed = <String>[];
    await tester.pumpWidget(
      _host(SbOtpInput(length: 3, onCompleted: completed.add)),
    );
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '1');
    await tester.enterText(fields.at(1), '2');
    await tester.enterText(fields.at(2), '3');
    await tester.pump();
    expect(completed, ['123']);
  });

  testWidgets('SbOtpInput clear resets every box and notifies', (tester) async {
    final changes = <String>[];
    final key = GlobalKey<State<SbOtpInput>>();
    await tester.pumpWidget(
      _host(SbOtpInput(key: key, length: 3, onChanged: changes.add)),
    );
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '1');
    await tester.enterText(fields.at(1), '2');
    await tester.pump();

    (key.currentState as dynamic).clear();
    await tester.pump();

    for (var i = 0; i < 3; i++) {
      final field = tester.widget<TextFormField>(fields.at(i));
      expect(field.controller!.text, isEmpty);
    }
    expect(changes.last, '');
  });

  testWidgets('SbOtpInput moves focus back on backspace in an empty box', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const SbOtpInput(length: 3)));
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '1');
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();

    final first = tester.widget<TextFormField>(fields.at(0));
    expect(first.controller!.text, isEmpty);
  });

  testWidgets('SbOtpInput can be disabled', (tester) async {
    await tester.pumpWidget(_host(const SbOtpInput(length: 3, enabled: false)));
    final first = tester.widget<TextFormField>(
      find.byType(TextFormField).first,
    );
    expect(first.enabled, isFalse);
  });
}
