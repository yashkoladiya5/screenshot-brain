import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_alert_banner.dart';
import 'package:screenshot_brain/core/components/sb_list_item.dart';
import 'package:screenshot_brain/core/components/sb_notification_banner.dart';
import 'package:screenshot_brain/core/components/sb_ribbon_banner.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

/// Widget tests for banners and tiles: alert banner types/accessibility,
/// notification banner callbacks, list tile taps and ribbon overlay.
void main() {
  testWidgets('SbAlertBanner shows its message and closes', (tester) async {
    var closed = 0;
    await tester.pumpWidget(
      _host(
        SbAlertBanner(
          message: 'Storage almost full',
          title: 'Heads up',
          onClose: () => closed++,
        ),
      ),
    );
    expect(find.text('Storage almost full'), findsOneWidget);
    expect(find.text('Heads up'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    expect(closed, 1);
  });

  testWidgets('SbAlertBanner exposes an accessible message', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        const SbAlertBanner(
          message: 'Offline',
          type: SbAlertBannerType.error,
        ),
      ),
    );
    expect(find.bySemanticsLabel(RegExp('Offline')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('SbAlertBanner renders every type without exceptions', (
    tester,
  ) async {
    for (final type in SbAlertBannerType.values) {
      await tester.pumpWidget(
        _host(SbAlertBanner(message: 'Message', type: type)),
      );
      expect(tester.takeException(), isNull, reason: 'type $type');
    }
  });

  testWidgets('SbNotificationBanner fires its action and close callbacks', (
    tester,
  ) async {
    var actioned = 0;
    var closed = 0;
    await tester.pumpWidget(
      _host(
        SbNotificationBanner(
          message: 'A new scan finished',
          onClose: () => closed++,
          action: TextButton(
            onPressed: () => actioned++,
            child: const Text('View'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('View'));
    expect(actioned, 1);
    await tester.tap(find.byIcon(Icons.close_rounded));
    expect(closed, 1);
  });

  testWidgets('SbListItem shows its content and forwards taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SbListItem(
          title: 'Receipt',
          subtitle: 'Jan 5 · Food',
          leading: const Icon(Icons.receipt),
          onTap: () => taps++,
        ),
      ),
    );
    expect(find.text('Receipt'), findsOneWidget);
    expect(find.text('Jan 5 · Food'), findsOneWidget);
    await tester.tap(find.text('Receipt'));
    expect(taps, 1);
  });

  testWidgets('SbRibbonBanner overlays its child', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbRibbonBanner(
          text: 'NEW',
          child: SizedBox(width: 180, height: 120, child: Text('PRODUCT')),
        ),
      ),
    );
    expect(find.text('PRODUCT'), findsOneWidget);
    expect(find.text('NEW'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
