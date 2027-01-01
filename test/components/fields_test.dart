import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_password_field.dart';
import 'package:screenshot_brain/core/components/sb_search_field.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

/// Widget tests for search and password fields: text reporting, clear button,
/// loading spinner, submission, visibility toggle and validator.
void main() {
  testWidgets('SbSearchField reports text and clears through its button', (
    tester,
  ) async {
    final controller = TextEditingController();
    final changes = <String>[];
    var cleared = 0;
    await tester.pumpWidget(
      _host(
        SbSearchField(
          controller: controller,
          onChanged: changes.add,
          onClear: () => cleared++,
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'coffee');
    expect(changes, contains('coffee'));
    await tester.pump();

    await tester.tap(find.byIcon(Icons.clear_rounded));
    await tester.pump();
    expect(controller.text, isEmpty);
    expect(cleared, 1);
    controller.dispose();
  });

  testWidgets('SbSearchField shows a spinner while loading', (tester) async {
    await tester.pumpWidget(
      _host(const SbSearchField(isLoading: true)),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('SbSearchField forwards submitted queries', (tester) async {
    final submitted = <String>[];
    await tester.pumpWidget(
      _host(SbSearchField(onSubmitted: submitted.add)),
    );
    await tester.enterText(find.byType(TextField), 'rent');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    expect(submitted, contains('rent'));
  });

  testWidgets('SbPasswordField toggles visibility', (tester) async {
    await tester.pumpWidget(_host(const SbPasswordField()));
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.obscureText, isTrue);

    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pump();
    final revealed = tester.widget<TextField>(find.byType(TextField));
    expect(revealed.obscureText, isFalse);

    await tester.tap(find.byIcon(Icons.visibility_off_outlined));
    await tester.pump();
    final hidden = tester.widget<TextField>(find.byType(TextField));
    expect(hidden.obscureText, isTrue);
  });

  testWidgets('SbPasswordField runs its validator', (tester) async {
    final formKey = GlobalKey<FormState>();
    await tester.pumpWidget(
      _host(
        Form(
          key: formKey,
          child: SbPasswordField(
            validator: (value) =>
                (value == null || value.length < 8) ? 'Too short' : null,
          ),
        ),
      ),
    );
    formKey.currentState!.validate();
    await tester.pump();
    expect(find.text('Too short'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'longenough');
    formKey.currentState!.validate();
    await tester.pump();
    expect(find.text('Too short'), findsNothing);
  });
}
