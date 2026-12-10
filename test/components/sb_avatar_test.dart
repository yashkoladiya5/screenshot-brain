import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_avatar.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('SbAvatar shows at most two initials in uppercase', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbAvatar(initials: 'yk')),
    );
    expect(find.text('YK'), findsOneWidget);
  });

  testWidgets('SbAvatar falls back to a placeholder for empty initials', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const SbAvatar(initials: '   ')));
    expect(find.text('?'), findsOneWidget);
  });

  testWidgets('SbAvatar keeps whole grapheme clusters', (tester) async {
    await tester.pumpWidget(_host(const SbAvatar(initials: '👨‍👩‍👧‍👦x')));
    expect(find.text('👨‍👩‍👧‍👦X'), findsOneWidget);
  });

  testWidgets('SbAvatar exposes its initials to semantics', (tester) async {
    await tester.pumpWidget(
      _host(const SbAvatar(initials: 'YK')),
    );
    expect(find.bySemanticsLabel('YK'), findsOneWidget);
  });

  testWidgets('SbAvatar includes the status in its semantic label', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbAvatar(
          initials: 'YK',
          statusColor: Colors.green,
          statusSemanticLabel: 'online',
        ),
      ),
    );
    expect(find.bySemanticsLabel('YK, online'), findsOneWidget);
  });
}
