import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_page_transition.dart';

Widget _destination() => const Scaffold(body: Text('DESTINATION'));

/// Widget tests for page transitions: fade push/pop, reduced-motion instant
/// landing and every transition type.
void main() {
  testWidgets('SbPageTransition pushes and pops a fade route', (tester) async {
    final navKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navKey,
        home: const Scaffold(body: Text('HOME')),
      ),
    );
    navKey.currentState!.push(
      SbPageTransition<void>(child: _destination()),
    );
    await tester.pumpAndSettle();
    expect(find.text('DESTINATION'), findsOneWidget);

    navKey.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbPageTransition lands instantly with motion off', (
    tester,
  ) async {
    final navKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(400, 700),
            disableAnimations: true,
          ),
          child: Navigator(
            key: navKey,
            onGenerateRoute: (settings) => MaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: Text('HOME')),
            ),
          ),
        ),
      ),
    );
    navKey.currentState!.push(
      SbPageTransition<void>(child: _destination()),
    );
    await tester.pump();
    expect(find.text('DESTINATION'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbPageTransition supports every transition type', (
    tester,
  ) async {
    for (final type in SbTransitionType.values) {
      final navKey = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navKey,
          home: const Scaffold(body: Text('HOME')),
        ),
      );
      navKey.currentState!.push(
        SbPageTransition<void>(type: type, child: _destination()),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('DESTINATION'),
        findsOneWidget,
        reason: 'transition $type should land on the destination',
      );
      expect(tester.takeException(), isNull);
    }
  });
}
