import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_pulsing_avatar.dart';
import 'package:screenshot_brain/core/components/sb_spotlight_overlay.dart';
import 'package:screenshot_brain/core/components/sb_timeline_view.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(
      body: Center(
        child: SizedBox(width: 320, child: SingleChildScrollView(child: child)),
      ),
    ),
  ),
);

void main() {
  testWidgets('SbPulsingAvatar renders with motion off and semantics', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        const SbPulsingAvatar(
          imageUrl: 'https://example.invalid/avatar.png',
          semanticLabel: 'Profile photo',
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(find.bySemanticsLabel(RegExp('Profile photo')), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('SbSpotlightOverlay highlights its target and dismisses', (
    tester,
  ) async {
    final targetKey = GlobalKey();
    var dismissed = 0;
    await tester.pumpWidget(
      _host(
        SbSpotlightOverlay(
          targetKey: targetKey,
          onDismiss: () => dismissed++,
          animateIn: false,
          child: Column(
            children: [
              Text(
                'TARGET BUTTON',
                key: targetKey,
              ),
              const Text('OTHER CONTENT'),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('TARGET BUTTON'), findsOneWidget);
    await tester.tap(find.byType(SbSpotlightOverlay), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(dismissed, 1);
  });

  testWidgets('SbTimelineView renders events with and without animation', (
    tester,
  ) async {
    final events = [
      const SbTimelineEvent(title: 'Scanned', time: '09:00'),
      const SbTimelineEvent(
        title: 'Categorised',
        time: '09:05',
        description: 'Marked as Food',
      ),
    ];
    await tester.pumpWidget(
      _host(SbTimelineView(events: events)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Scanned'), findsOneWidget);
    expect(find.text('Categorised'), findsOneWidget);
    expect(find.text('Marked as Food'), findsOneWidget);

    await tester.pumpWidget(
      _host(SbTimelineView(events: events, isAnimated: false)),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
