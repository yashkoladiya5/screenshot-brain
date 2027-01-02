import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/theme/app_theme.dart';
import 'package:screenshot_brain/features/permissions/screens/permission_screen.dart';
import 'package:screenshot_brain/features/settings/providers/database_diagnostics_provider.dart';
import 'package:screenshot_brain/features/home/providers/home_provider.dart';
import 'package:screenshot_brain/services/connectivity_service.dart';
import 'package:screenshot_brain/features/settings/providers/settings_provider.dart';
import 'package:screenshot_brain/features/settings/screens/settings_screen.dart';
import 'package:screenshot_brain/features/screenshots/providers/screenshot_provider.dart';
import 'package:screenshot_brain/services/permission_service.dart';

/// Minimal in-memory fake behind the [SettingsPersistence] seam (no plugins,
/// no filesystem) shared by the screen tests below.
class _FakeSettingsPersistence implements SettingsPersistence {
  _FakeSettingsPersistence({this.stored});

  AppSettings? stored;
  final List<AppSettings> saves = [];

  @override
  Future<AppSettings?> load() async => stored;

  @override
  Future<void> save(AppSettings settings) async {
    saves.add(settings);
    stored = settings;
  }
}

/// Settles async restore/save microtasks inside the widget tree.
Future<void> _settle(WidgetTester tester) =>
    tester.pumpAndSettle(const Duration(milliseconds: 800));

Widget _wrapSettings(Widget child, List<Override> overrides) => ProviderScope(
  overrides: overrides,
  child: MaterialApp(theme: ScreenshotBrainTheme.light, home: child),
);

/// Selected value of the theme radios currently rendered: the ancestor
/// RadioGroup holds the group value, and a tile is selected when its own
/// value equals it.
ThemeMode? _selectedTheme(WidgetTester tester) {
  final group = tester.widget<RadioGroup<ThemeMode>>(
    find
        .ancestor(
          of: find.byType(RadioListTile<ThemeMode>),
          matching: find.byType(RadioGroup<ThemeMode>),
        )
        .first,
  );
  final selected = group.groupValue;
  if (selected == null) return null;
  final tileSelected = find.byWidgetPredicate(
    (w) => w is RadioListTile<ThemeMode> && w.value == selected,
  );
  return tileSelected.evaluate().isNotEmpty ? selected : null;
}

void main() {
  group('SettingsScreen data maintenance', () {
    testWidgets('clear library requires both confirmations and then runs', (
      tester,
    ) async {
      var clears = 0;
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        _wrapSettings(const SettingsScreen(), [
          settingsProvider.overrideWith(
            (ref) => SettingsNotifier(persistence: _FakeSettingsPersistence()),
          ),
          clearLibraryProvider.overrideWithValue(() async {
            clears++;
          }),
        ]),
      );
      await _settle(tester);

      await tester.tap(find.byKey(const Key('clearLibrary')));
      await tester.pumpAndSettle();
      expect(find.text('Clear Library?'), findsOneWidget);

      // Cancelling the first dialog leaves everything untouched.
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(clears, 0);

      await tester.tap(find.byKey(const Key('clearLibrary')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('clearLibraryStepOne')));
      await tester.pumpAndSettle();
      expect(find.text('Delete Everything?'), findsOneWidget);
      expect(clears, 0, reason: 'the second confirmation must gate the wipe');

      await tester.tap(find.byKey(const Key('clearLibraryConfirm')));
      await tester.pumpAndSettle();

      expect(clears, 1);
      expect(find.text('Library cleared.'), findsOneWidget);
    });

    testWidgets('clear library ignores a second tap while the wipe is running', (
      tester,
    ) async {
      var clears = 0;
      final gate = Completer<void>();
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        _wrapSettings(const SettingsScreen(), [
          settingsProvider.overrideWith(
            (ref) => SettingsNotifier(persistence: _FakeSettingsPersistence()),
          ),
          clearLibraryProvider.overrideWithValue(() async {
            clears++;
            await gate.future;
          }),
        ]),
      );
      await _settle(tester);

      await tester.tap(find.byKey(const Key('clearLibrary')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('clearLibraryStepOne')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('clearLibraryConfirm')));
      await tester.pump();
      expect(clears, 1);

      final clearTile = find.byKey(const Key('clearLibrary'));
      await tester.tap(clearTile, warnIfMissed: false);
      await tester.pump();
      expect(find.text('Clear Library?'), findsNothing);
      expect(clears, 1);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('Library cleared.'), findsOneWidget);

      await tester.tap(clearTile);
      await tester.pumpAndSettle();
      expect(find.text('Clear Library?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
    });

    testWidgets('recent searches can be cleared from settings', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fake = _FakeSettingsPersistence(
        stored: const AppSettings(recentSearches: ['gpay', 'invoice']),
      );
      await tester.pumpWidget(
        _wrapSettings(const SettingsScreen(), [
          settingsProvider.overrideWith(
            (ref) => SettingsNotifier(persistence: fake),
          ),
        ]),
      );
      await _settle(tester);

      final tile = find.byKey(const Key('clearRecentSearchesTile'));
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      await tester.pumpAndSettle();

      expect(fake.stored!.recentSearches, isEmpty);
      expect(find.text('Recent searches cleared.'), findsOneWidget);
    });

    testWidgets('rescan tile reports the pending backlog', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        _wrapSettings(const SettingsScreen(), [
          settingsProvider.overrideWith(
            (ref) => SettingsNotifier(persistence: _FakeSettingsPersistence()),
          ),
          homeStatsProvider.overrideWith(
            (ref) async => const HomeStats(
              screenshotCount: 5,
              expenseCount: 0,
              unprocessedCount: 3,
              totalExpenses: 0,
              recentExpenses: [],
            ),
          ),
        ]),
      );
      await _settle(tester);

      expect(find.text('Look for screenshots · 3 pending'), findsOneWidget);
    });

    testWidgets('database tile reports status and can be refreshed', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        _wrapSettings(const SettingsScreen(), [
          settingsProvider.overrideWith(
            (ref) => SettingsNotifier(
              persistence: _FakeSettingsPersistence(
                stored: const AppSettings(ocrOnWifiOnly: true),
              ),
            ),
          ),
          databaseDiagnosticsProvider.overrideWith(
            (ref) async => const DatabaseDiagnostics(
              initialized: false,
              screenshotCount: 0,
              expenseCount: 0,
            ),
          ),
          onlineStateProvider.overrideWith((ref) => Stream.value(true)),
          wifiStateProvider.overrideWith((ref) => Stream.value(true)),
        ]),
      );
      await _settle(tester);

      expect(find.text('Local database not opened yet'), findsOneWidget);
      expect(find.byKey(const Key('settingsPermissionsTile')), findsOneWidget);
      expect(find.byKey(const Key('settingsLicensesTile')), findsOneWidget);
      expect(find.text('Wi-Fi'), findsOneWidget);
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      final copy = find.byKey(const Key('copyDatabaseDiagnostics'));
      await tester.ensureVisible(copy);
      await tester.tap(copy);
      await tester.pumpAndSettle();

      expect(copied, contains('Local database not opened yet'));
      expect(find.text('Database status copied.'), findsOneWidget);

      final refresh = find.byKey(const Key('refreshDatabaseDiagnostics'));
      await tester.ensureVisible(refresh);
      await tester.tap(refresh);
      await tester.pumpAndSettle();

      expect(find.text('Local database not opened yet'), findsOneWidget);
    });
  });

  group('SettingsScreen persistence', () {
    test('screenshot sort persists through the notifier', () async {
      final fake = _FakeSettingsPersistence();
      final notifier = SettingsNotifier(persistence: fake);
      addTearDown(notifier.dispose);

      notifier.setScreenshotSort('oldest');
      await Future<void>.delayed(Duration.zero);

      expect(fake.stored!.screenshotSort, 'oldest');
    });

    testWidgets('auto-scan switch persists through the notifier seam', (
      tester,
    ) async {
      final fake = _FakeSettingsPersistence();
      await tester.pumpWidget(
        _wrapSettings(const SettingsScreen(), [
          settingsProvider.overrideWith(
            (ref) => SettingsNotifier(persistence: fake),
          ),
        ]),
      );
      await _settle(tester);

      expect(tester.widget<Switch>(find.byType(Switch).first).value, isTrue);
      await tester.tap(find.byType(Switch).first);
      await _settle(tester);

      // The switch wrote through the notifier (and thus persistence), not
      // just local widget state.
      expect(fake.saves, hasLength(1));
      expect(fake.saves.single.autoScanEnabled, isFalse);
      expect(tester.widget<Switch>(find.byType(Switch).first).value, isFalse);
    });

    testWidgets('Wi-Fi-only switch persists the flipped bool', (tester) async {
      final fake = _FakeSettingsPersistence();
      await tester.pumpWidget(
        _wrapSettings(const SettingsScreen(), [
          settingsProvider.overrideWith(
            (ref) => SettingsNotifier(persistence: fake),
          ),
        ]),
      );
      await _settle(tester);

      await tester.tap(find.byType(Switch).last);
      await _settle(tester);

      expect(fake.saves.single.ocrOnWifiOnly, isTrue);
    });

    testWidgets(
      'theme radio writes the ThemeMode enum, kept across navigation',
      (tester) async {
        final fake = _FakeSettingsPersistence();
        await tester.pumpWidget(
          _wrapSettings(const SettingsScreen(), [
            settingsProvider.overrideWith(
              (ref) => SettingsNotifier(persistence: fake),
            ),
          ]),
        );
        await _settle(tester);

        final darkTile = find.byWidgetPredicate(
          (w) => w is RadioListTile<ThemeMode> && w.value == ThemeMode.dark,
        );
        await tester.ensureVisible(darkTile);
        await tester.tap(darkTile);
        await _settle(tester);

        expect(fake.stored!.themeMode, ThemeMode.dark);

        // Navigate away and back: the selection is still dark (same store),
        // i.e. the change really persisted, not just repainted.
        await tester.pumpWidget(
          _wrapSettings(const Scaffold(body: Text('elsewhere')), [
            settingsProvider.overrideWith(
              (ref) => SettingsNotifier(persistence: fake),
            ),
          ]),
        );
        await _settle(tester);
        await tester.pumpWidget(
          _wrapSettings(const SettingsScreen(), [
            settingsProvider.overrideWith(
              (ref) => SettingsNotifier(persistence: fake),
            ),
          ]),
        );
        await _settle(tester);

        // The Appearance radios live below the fold in the lazy ListView.
        final darkAgain = find.byWidgetPredicate(
          (w) => w is RadioListTile<ThemeMode> && w.value == ThemeMode.dark,
        );
        await tester.scrollUntilVisible(
          darkAgain,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(_selectedTheme(tester), ThemeMode.dark);
      },
    );

    testWidgets('interval picker writes whole hours that reach the store', (
      tester,
    ) async {
      final fake = _FakeSettingsPersistence();
      await tester.pumpWidget(
        _wrapSettings(const SettingsScreen(), [
          settingsProvider.overrideWith(
            (ref) => SettingsNotifier(persistence: fake),
          ),
        ]),
      );
      await _settle(tester);

      await tester.tap(find.text('Scan Interval'));
      await _settle(tester);
      await tester.tap(find.text('48 hours'));
      await _settle(tester);

      // Same unit on both sides of the seam: the picker writes hours and the
      // store holds hours (the scanner gate consumes Duration(hours: ...)).
      expect(fake.stored!.scanIntervalHours, 48);
      expect(find.text('Every 2 days'), findsOneWidget);
    });

    testWidgets('interval picker offers hourly and weekly bounds', (
      tester,
    ) async {
      final fake = _FakeSettingsPersistence();
      await tester.pumpWidget(
        _wrapSettings(const SettingsScreen(), [
          settingsProvider.overrideWith(
            (ref) => SettingsNotifier(persistence: fake),
          ),
        ]),
      );
      await _settle(tester);

      await tester.tap(find.text('Scan Interval'));
      await _settle(tester);
      await tester.tap(find.text('Hourly'));
      await _settle(tester);

      expect(fake.stored!.scanIntervalHours, 1);
      expect(find.text('Hourly'), findsOneWidget);

      await tester.tap(find.text('Scan Interval'));
      await _settle(tester);
      await tester.ensureVisible(find.text('Weekly'));
      await tester.tap(find.text('Weekly'));
      await _settle(tester);

      expect(fake.stored!.scanIntervalHours, 168);
      expect(find.text('Weekly'), findsOneWidget);
    });

    testWidgets('interval picker marks a restored non-preset interval', (
      tester,
    ) async {
      final fake = _FakeSettingsPersistence(
        stored: const AppSettings(scanIntervalHours: 3),
      );
      await tester.pumpWidget(
        _wrapSettings(const SettingsScreen(), [
          settingsProvider.overrideWith(
            (ref) => SettingsNotifier(persistence: fake),
          ),
        ]),
      );
      await _settle(tester);

      await tester.tap(find.text('Scan Interval'));
      await _settle(tester);

      final tile = tester.widget<RadioListTile<int>>(
        find.byKey(const Key('scanInterval_3')),
      );
      expect(tile.value, 3);
      final group = tester.widget<RadioGroup<int>>(
        find.byType(RadioGroup<int>),
      );
      expect(group.groupValue, 3);
    });

    testWidgets(
      'restart over a seeded store shows the stored settings, not defaults',
      (tester) async {
        // A previous session saved dark theme, 6h cadence, auto-scan off.
        // The screen must render THAT state after a restart.
        final fake = _FakeSettingsPersistence(
          stored: const AppSettings(
            autoScanEnabled: false,
            scanIntervalHours: 6,
            themeMode: ThemeMode.dark,
          ),
        );
        await tester.pumpWidget(
          _wrapSettings(const SettingsScreen(), [
            settingsProvider.overrideWith(
              (ref) => SettingsNotifier(persistence: fake),
            ),
          ]),
        );
        await _settle(tester);

        expect(tester.widget<Switch>(find.byType(Switch).first).value, isFalse);
        // Auto-scan is off, so the interval row says so next to the cadence.
        expect(find.text('Every 6 hours (auto-scan off)'), findsOneWidget);
        await tester.ensureVisible(find.text('Always use the dark theme'));
        expect(_selectedTheme(tester), ThemeMode.dark);
      },
    );

    testWidgets('rescan dialog dismisses without mutating settings', (
      tester,
    ) async {
      final fake = _FakeSettingsPersistence();
      await tester.pumpWidget(
        _wrapSettings(const SettingsScreen(), [
          settingsProvider.overrideWith(
            (ref) => SettingsNotifier(persistence: fake),
          ),
        ]),
      );
      await _settle(tester);

      final rescanTile = find.text('Rescan All Screenshots');
      await tester.scrollUntilVisible(
        rescanTile,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(rescanTile);
      await _settle(tester);
      expect(find.text('Rescan All?'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await _settle(tester);
      expect(find.text('Rescan All?'), findsNothing);
      expect(fake.saves, isEmpty);
    });
  });

  group('PermissionScreen granted-state guard (double-prompt defect)', () {
    testWidgets('a re-check that lands on granted shows Continue and never '
        'fires the request seam', (tester) async {
      // Real trigger: user is in the 'restricted' state and presses 'Re-check
      // Access'; the check comes back GRANTED. Navigation is requested but
      // the screen stays interactive for a moment (async route change / a
      // no-op navigation seam). From there the button must NOT offer
      // 'Grant Access' nor invoke the request seam — that is the double
      // prompt the screen's own contract forbids.
      var checkCalls = 0;
      var requestCalls = 0;
      var navigations = 0;
      final checkQueue = <GalleryPermissionStatus>[
        GalleryPermissionStatus.restricted,
        GalleryPermissionStatus.granted,
      ];

      Widget build() => MaterialApp(
        home: PermissionScreen(
          checkPermission: () async {
            final status = checkQueue.first;
            if (checkQueue.length > 1) {
              checkQueue.removeAt(0);
            }
            checkCalls++;
            return GalleryPermissionResult(status);
          },
          requestPermission: () async {
            requestCalls++;
            return const GalleryPermissionResult(
              GalleryPermissionStatus.granted,
            );
          },
          purposeExplainer: PermissionService.purposeExplanationFor,
          onPermissionGranted: (_) => navigations++,
        ),
      );

      await tester.pumpWidget(build());
      await _settle(tester);
      expect(find.text('Re-check Access'), findsOneWidget);

      await tester.tap(find.byKey(const Key('permissionPrimaryButton')));
      await _settle(tester);
      expect(checkCalls, 2);
      expect(navigations, 1);

      // Granted UI: the primary action must be 'Continue', never a new
      // permission request.
      expect(find.text('Grant Access'), findsNothing);
      expect(find.text('Continue'), findsOneWidget);

      await tester.tap(find.byKey(const Key('permissionPrimaryButton')));
      await _settle(tester);
      expect(requestCalls, 0);
      expect(navigations, 2);
    });

    testWidgets('granted state can re-check access without navigating', (
      tester,
    ) async {
      var checkCalls = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: PermissionScreen(
            checkPermission: () async {
              checkCalls++;
              return const GalleryPermissionResult(
                GalleryPermissionStatus.granted,
              );
            },
            requestPermission: () async =>
                const GalleryPermissionResult(GalleryPermissionStatus.granted),
            purposeExplainer: PermissionService.purposeExplanationFor,
            onPermissionGranted: (_) {},
          ),
        ),
      );
      await _settle(tester);
      expect(checkCalls, 1);

      await tester.tap(find.byKey(const Key('permissionRecheck')));
      await _settle(tester);

      expect(checkCalls, 2);
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('denied state still requests exactly once (fix must not '
        'break the normal path)', (tester) async {
      var requestCalls = 0;
      var navigations = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: PermissionScreen(
            checkPermission: () async =>
                const GalleryPermissionResult(GalleryPermissionStatus.denied),
            requestPermission: () async {
              requestCalls++;
              return const GalleryPermissionResult(
                GalleryPermissionStatus.granted,
              );
            },
            purposeExplainer: PermissionService.purposeExplanationFor,
            onPermissionGranted: (_) => navigations++,
          ),
        ),
      );
      await _settle(tester);

      await tester.tap(find.byKey(const Key('permissionPrimaryButton')));
      await _settle(tester);
      expect(requestCalls, 1);
      expect(navigations, 1);
      // After the request lands granted, the screen (still visible until the
      // route swap completes) must already show the safe 'Continue' label.
      expect(find.text('Grant Access'), findsNothing);
      expect(find.text('Continue'), findsOneWidget);
    });
  });
}
