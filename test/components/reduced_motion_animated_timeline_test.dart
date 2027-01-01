import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_timeline.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 600),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: child),
  ),
);

List<TimelineItem> _items() => [
  TimelineItem(title: 'Ordered', subtitle: 'Jan 1', isCompleted: true),
  TimelineItem(title: 'Shipped', subtitle: 'Jan 3', isCompleted: true),
  TimelineItem(title: 'Delivered', subtitle: 'Jan 5'),
];

/// Widget tests for the animated timeline: reduced-motion finished trail,
/// animated line and milestone announcements.
void main() {
  testWidgets('SbAnimatedTimeline renders the finished trail with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbAnimatedTimeline(items: _items()),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(find.text('Ordered'), findsOneWidget);
    expect(find.text('Delivered'), findsOneWidget);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbAnimatedTimeline animates the line when motion is allowed', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbAnimatedTimeline(items: _items()),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('SbAnimatedTimeline announces each milestone and its state', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        SbAnimatedTimeline(items: _items()),
        disableAnimations: true,
      ),
    );
    expect(find.bySemanticsLabel(RegExp('Ordered')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Delivered')), findsOneWidget);
    semantics.dispose();
  });
}
