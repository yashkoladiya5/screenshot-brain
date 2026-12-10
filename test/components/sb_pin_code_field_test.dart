import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_pin_code_field.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbPinCodeField reports completion once', (tester) async {
    final completed = <String>[];
    await tester.pumpWidget(
      _host(
        SbPinCodeField(
          length: 4,
          onChanged: (_) {},
          onCompleted: completed.add,
        ),
      ),
    );
    final fields = find.byType(TextField);
    for (var i = 0; i < 4; i++) {
      await tester.enterText(fields.at(i), '${i + 1}');
    }
    await tester.pump();
    expect(completed, ['1234']);
  });

  testWidgets('SbPinCodeField rebuilds its boxes when the length changes', (
    tester,
  ) async {
    Widget build(int length) => _host(
      SbPinCodeField(
        key: const ValueKey('pin'),
        length: length,
        onChanged: (_) {},
      ),
    );

    await tester.pumpWidget(build(4));
    expect(find.byType(TextField), findsNWidgets(4));
    await tester.pumpWidget(build(6));
    expect(find.byType(TextField), findsNWidgets(6));
  });

  testWidgets('SbPinCodeField clears the previous box on backspace', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(SbPinCodeField(length: 4, onChanged: (_) {})),
    );
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '1');
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();

    final first = tester.widget<TextField>(fields.at(0));
    expect(first.controller!.text, isEmpty);
  });

  testWidgets('SbPinCodeField exposes a group label', (tester) async {
    await tester.pumpWidget(
      _host(
        SbPinCodeField(length: 4, semanticLabel: 'Card PIN', onChanged: (_) {}),
      ),
    );
    expect(find.bySemanticsLabel(RegExp('Card PIN')), findsOneWidget);
  });
}
