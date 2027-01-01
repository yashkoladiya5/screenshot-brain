import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_pill_badge.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: disableAnimations),
    child: Scaffold(body: Center(child: child)),
  ),
);

/// Widget tests for the pill badge: text/semantic label, pulsing enablement
/// and reduced-motion static rendering.
void main() {
  testWidgets('renders text and exposes the semantic label', (tester) async {
    await tester.pumpWidget(_host(const SbPillBadge(text: 'NEW')));
    expect(find.text('NEW'), findsOneWidget);
    expect(find.bySemanticsLabel('NEW'), findsOneWidget);
  });

  testWidgets('custom semanticLabel replaces the visible text for readers',
      (tester) async {
    await tester.pumpWidget(
      _host(const SbPillBadge(text: '3', semanticLabel: '3 unread')),
    );
    expect(find.bySemanticsLabel('3 unread'), findsOneWidget);
  });

  testWidgets('pulses only when enabled and motion is allowed', (tester) async {
    await tester.pumpWidget(
      _host(const SbPillBadge(text: 'LIVE', isPulsing: true)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == '_PulsingWrapper',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion renders the static badge', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbPillBadge(text: 'LIVE', isPulsing: true),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(
      find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == '_PulsingWrapper',
      ),
      findsNothing,
    );
    expect(find.text('LIVE'), findsOneWidget);
  });
}
