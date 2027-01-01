import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_password_strength.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

/// Widget tests for the password strength meter: weak/strong reporting, live
/// announcement and updates as the password improves.
void main() {
  testWidgets('SbPasswordStrengthMeter reports weak passwords', (tester) async {
    await tester.pumpWidget(_host(const SbPasswordStrengthMeter(password: 'abc')));
    expect(find.text('Weak'), findsOneWidget);
  });

  testWidgets('SbPasswordStrengthMeter reports strong passwords', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbPasswordStrengthMeter(password: 'Sup3r\$ecretPass!')),
    );
    expect(find.text('Strong'), findsOneWidget);
  });

  testWidgets('SbPasswordStrengthMeter announces the strength live', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_host(const SbPasswordStrengthMeter(password: 'abc')));
    expect(
      find.bySemanticsLabel(RegExp('Password strength: Weak')),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('SbPasswordStrengthMeter updates when the password improves', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbPasswordStrengthMeter(password: 'abc')),
    );
    expect(find.text('Weak'), findsOneWidget);
    await tester.pumpWidget(
      _host(const SbPasswordStrengthMeter(password: 'Sup3r\$ecretPass!')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Strong'), findsOneWidget);
  });
}
