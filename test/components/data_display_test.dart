import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_alert.dart';
import 'package:screenshot_brain/core/components/sb_chat_bubble.dart';
import 'package:screenshot_brain/core/components/sb_statistic.dart';
import 'package:screenshot_brain/core/components/sb_tag.dart';
import 'package:screenshot_brain/core/components/sb_timeline_node.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

/// Widget tests for data display widgets: statistic, chat bubble, tag, alert
/// and timeline node rendering/connectors.
void main() {
  testWidgets('SbStatistic shows label, value and trend', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbStatistic(
          label: 'Total spend',
          value: '₹4,320',
          trendValue: '12%',
          isPositiveTrend: true,
        ),
      ),
    );
    expect(find.text('Total spend'), findsOneWidget);
    expect(find.text('₹4,320'), findsOneWidget);
    expect(find.textContaining('12%'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbChatBubble renders sender and receiver variants', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const SbChatBubble(message: 'Hello', isSender: true)),
    );
    expect(find.text('Hello'), findsOneWidget);

    await tester.pumpWidget(
      _host(
        const SbChatBubble(
          message: 'Reply',
          isSender: false,
          time: '12:30',
        ),
      ),
    );
    expect(find.text('Reply'), findsOneWidget);
    expect(find.text('12:30'), findsOneWidget);
  });

  testWidgets('SbTag fires its delete callback', (tester) async {
    var deleted = 0;
    await tester.pumpWidget(
      _host(
        SbTag(label: 'Food', onDeleted: () => deleted++),
      ),
    );
    expect(find.text('Food'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    expect(deleted, 1);
  });

  testWidgets('SbTag hides the delete affordance without a callback', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const SbTag(label: 'Read only')));
    expect(find.byIcon(Icons.close_rounded), findsNothing);
  });

  testWidgets('SbAlert shows its copy and closes', (tester) async {
    var closed = 0;
    await tester.pumpWidget(
      _host(
        SbAlert(
          title: 'Low storage',
          description: 'Free up some space to keep scanning.',
          onClose: () => closed++,
        ),
      ),
    );
    expect(find.text('Low storage'), findsOneWidget);
    expect(
      find.text('Free up some space to keep scanning.'),
      findsOneWidget,
    );
    await tester.tap(find.byIcon(Icons.close_rounded));
    expect(closed, 1);
  });

  testWidgets('SbTimelineNode renders title, subtitle and child', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbTimelineNode(
          title: Text('Scanned'),
          subtitle: Text('Jan 5'),
          isCompleted: true,
          child: Text('NODE CHILD'),
        ),
      ),
    );
    expect(find.text('Scanned'), findsOneWidget);
    expect(find.text('Jan 5'), findsOneWidget);
    expect(find.text('NODE CHILD'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbTimelineNode draws the connector above mid-list nodes only',
      (tester) async {
    // isFirst was accepted and ignored: a non-first node must paint a
    // connector segment above its dot, the first node must not.
    await tester.pumpWidget(
      _host(
        const Column(children: [
          SbTimelineNode(title: Text('First'), isFirst: true),
        ]),
      ),
    );
    final firstPositions = find.byType(Positioned).evaluate().length;

    await tester.pumpWidget(
      _host(
        const Column(children: [
          SbTimelineNode(title: Text('Middle')),
        ]),
      ),
    );
    final midPositions = find.byType(Positioned).evaluate().length;
    expect(midPositions, firstPositions + 1);
    expect(tester.takeException(), isNull);
  });
}
