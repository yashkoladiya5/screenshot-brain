import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_number_stepper.dart';
import 'package:screenshot_brain/core/components/sb_otp_input.dart';
import 'package:screenshot_brain/core/components/sb_pin_code_field.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

/// Widget tests for input fields: OTP completion/partial callbacks, PIN field,
/// number stepper increment/clamping and reversed range.
void main() {
  testWidgets('SbOtpInput reports completion once the code is filled', (
    tester,
  ) async {
    String? completed;
    await tester.pumpWidget(
      _host(
        SbOtpInput(
          length: 4,
          autofocus: false,
          onCompleted: (code) => completed = code,
        ),
      ),
    );
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(4));
    for (var i = 0; i < 4; i++) {
      await tester.enterText(fields.at(i), '${i + 1}');
      await tester.pump();
    }
    expect(completed, '1234');
  });

  testWidgets('SbOtpInput reports partial codes through onChanged', (
    tester,
  ) async {
    final changes = <String>[];
    await tester.pumpWidget(
      _host(
        SbOtpInput(
          length: 3,
          autofocus: false,
          onChanged: changes.add,
        ),
      ),
    );
    await tester.enterText(find.byType(TextField).first, '9');
    await tester.pump();
    expect(changes, contains('9'));
  });

  testWidgets('SbPinCodeField reports a completed pin', (tester) async {
    String? completed;
    final changes = <String>[];
    await tester.pumpWidget(
      _host(
        SbPinCodeField(
          length: 4,
          onChanged: changes.add,
          onCompleted: (pin) => completed = pin,
        ),
      ),
    );
    final fields = find.byType(TextField);
    for (var i = 0; i < 4; i++) {
      await tester.enterText(fields.at(i), '${i + 1}');
      await tester.pump();
    }
    expect(completed, '1234');
    expect(changes, isNotEmpty);
  });

  testWidgets('SbNumberStepper increments and clamps at the maximum', (
    tester,
  ) async {
    var value = 9;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => _host(
          SbNumberStepper(
            value: value,
            max: 10,
            onChanged: (next) => setState(() => value = next),
          ),
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pump();
    expect(value, 10);

    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pump();
    expect(value, 10);
  });

  testWidgets('SbNumberStepper normalizes a reversed range', (tester) async {
    await tester.pumpWidget(
      _host(
        SbNumberStepper(
          value: 5,
          min: 10,
          max: 0,
          onChanged: (_) {},
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
