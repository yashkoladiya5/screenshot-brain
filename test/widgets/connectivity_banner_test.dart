import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/theme/app_theme.dart';
import 'package:screenshot_brain/features/screenshots/widgets/connectivity_banner.dart';
import 'package:screenshot_brain/features/settings/providers/settings_provider.dart';
import 'package:screenshot_brain/services/connectivity_service.dart';

Widget _wrap(ProviderContainer container) => UncontrolledProviderScope(
  container: container,
  child: MaterialApp(
    theme: ScreenshotBrainTheme.light,
    home: const Scaffold(body: ConnectivityBanner()),
  ),
);

ProviderContainer _container({required bool online, required bool onWifi}) {
  return ProviderContainer(
    overrides: [
      onlineStateProvider.overrideWith((ref) => Stream.value(online)),
      wifiStateProvider.overrideWith((ref) => Stream.value(onWifi)),
    ],
  );
}

/// Widget tests for the connectivity banner: offline warnings, Wi-Fi-only OCR
/// messaging and live-region announcements.
void main() {
  testWidgets('shows the offline warning regardless of the Wi-Fi setting', (
    tester,
  ) async {
    final container = _container(online: false, onWifi: false);
    addTearDown(container.dispose);

    await tester.pumpWidget(_wrap(container));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('connectivityBanner')), findsOneWidget);
    expect(find.textContaining('You are offline'), findsOneWidget);
    expect(find.byKey(const Key('connectivityBannerSettings')), findsOneWidget);
  });

  testWidgets('hides mobile data unless OCR is Wi-Fi only', (tester) async {
    final container = _container(online: true, onWifi: false);
    addTearDown(container.dispose);

    await tester.pumpWidget(_wrap(container));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('connectivityBanner')), findsNothing);

    container.read(settingsProvider.notifier).toggleOcrWifiOnly();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('connectivityBanner')), findsOneWidget);
    expect(find.textContaining('Mobile data'), findsOneWidget);
  });

  testWidgets('hides entirely on Wi-Fi', (tester) async {
    final container = _container(online: true, onWifi: true);
    addTearDown(container.dispose);

    await tester.pumpWidget(_wrap(container));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('connectivityBanner')), findsNothing);
  });

  testWidgets('banner message is announced as a live region', (tester) async {
    final semantics = tester.ensureSemantics();
    final container = _container(online: false, onWifi: false);
    addTearDown(container.dispose);

    await tester.pumpWidget(_wrap(container));
    await tester.pumpAndSettle();

    final node = tester.getSemantics(find.textContaining('You are offline'));
    expect(node.flagsCollection.isLiveRegion, isTrue);
    semantics.dispose();
  });
}
