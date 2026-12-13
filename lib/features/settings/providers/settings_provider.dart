import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Immutable application settings.
///
/// This is the single source of truth for user preferences. Equality is
/// value-based so that [StateNotifier] skips redundant notifications when a
/// mutation produces an identical state.
class AppSettings {
  final bool autoScanEnabled;
  final bool ocrOnWifiOnly;
  final int scanIntervalHours;
  final ThemeMode themeMode;

  /// Most recent distinct search queries, newest first.
  final List<String> recentSearches;

  /// Library sort order name (`newest`, `oldest`, `largest`, `smallest`).
  final String screenshotSort;

  /// Maximum number of recent queries kept.
  static const int maxRecentSearches = 5;

  const AppSettings({
    this.autoScanEnabled = true,
    this.ocrOnWifiOnly = false,
    this.scanIntervalHours = 24,
    this.themeMode = ThemeMode.system,
    this.recentSearches = const [],
    this.screenshotSort = 'newest',
  });

  AppSettings copyWith({
    bool? autoScanEnabled,
    bool? ocrOnWifiOnly,
    int? scanIntervalHours,
    ThemeMode? themeMode,
    List<String>? recentSearches,
    String? screenshotSort,
  }) {
    return AppSettings(
      autoScanEnabled: autoScanEnabled ?? this.autoScanEnabled,
      ocrOnWifiOnly: ocrOnWifiOnly ?? this.ocrOnWifiOnly,
      scanIntervalHours: scanIntervalHours ?? this.scanIntervalHours,
      themeMode: themeMode ?? this.themeMode,
      recentSearches: recentSearches ?? this.recentSearches,
      screenshotSort: screenshotSort ?? this.screenshotSort,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppSettings &&
        other.autoScanEnabled == autoScanEnabled &&
        other.ocrOnWifiOnly == ocrOnWifiOnly &&
        other.scanIntervalHours == scanIntervalHours &&
        other.themeMode == themeMode &&
        other.screenshotSort == screenshotSort &&
        listEquals(other.recentSearches, recentSearches);
  }

  @override
  int get hashCode => Object.hash(
    autoScanEnabled,
    ocrOnWifiOnly,
    scanIntervalHours,
    themeMode,
    Object.hashAll(recentSearches),
    screenshotSort,
  );

  /// Scan interval as a [Duration], for schedulers and countdown labels.
  ///
  /// Uses the repaired value: a corrupted persisted interval (0, negative or
  /// beyond a week) must not build a Duration the scheduler then treats as
  /// "always due" or "never due".
  Duration get scanInterval => Duration(hours: safeScanIntervalHours);

  /// True when automatic scanning is on and the interval is sane. Guards the
  /// scheduler against a corrupted persisted value.
  bool get isAutoScanEffective =>
      autoScanEnabled && scanIntervalHours >= 1 && scanIntervalHours <= 168;

  /// Human label for the scan interval, e.g. `Every 6 hours`, `Daily`,
  /// `Weekly`.
  String get scanIntervalLabel {
    if (scanIntervalHours <= 1) return 'Hourly';
    if (scanIntervalHours < 24) return 'Every $scanIntervalHours hours';
    if (scanIntervalHours == 24) return 'Daily';
    if (scanIntervalHours == 168) return 'Weekly';
    final days = scanIntervalHours ~/ 24;
    // 25..47 hours used to read "Every 1 days"; singular units keep the
    // settings row grammatical for intervals that do not land on a day.
    return days == 1 ? 'Every day' : 'Every $days days';
  }

  /// Human label for the selected theme mode.
  String get themeModeLabel => switch (themeMode) {
    ThemeMode.system => 'System',
    ThemeMode.light => 'Light',
    ThemeMode.dark => 'Dark',
  };

  /// True when the user has changed anything from the shipped defaults.
  bool get isCustomized => this != const AppSettings();

  /// The closest allowed scan interval, clamped to one hour..one week. Guards
  /// a picker or restored value from writing an interval the scheduler
  /// considers invalid.
  int get safeScanIntervalHours => scanIntervalHours.clamp(1, 168);

  /// A short summary of the active automations for the settings header:
  /// `Auto scan off · OCR on Wi-Fi only`, or `All set` at the defaults.
  String get automationSummary {
    if (!isAutoScanEffective) {
      return ocrOnWifiOnly
          ? 'Auto scan off · OCR on Wi-Fi only'
          : 'Auto scanning is off';
    }
    final base = scanIntervalLabel;
    return ocrOnWifiOnly
        ? '$base · OCR on Wi-Fi only'
        : '$base · OCR on any network';
  }

  /// Copies with the scan interval clamped to the valid range, used when a
  /// persisted settings document is restored from disk.
  AppSettings withClampedInterval() =>
      copyWith(scanIntervalHours: safeScanIntervalHours);

  @override
  String toString() =>
      'AppSettings(autoScan: $autoScanEnabled, wifiOnlyOcr: $ocrOnWifiOnly, '
      'interval: ${scanIntervalHours}h, theme: ${themeMode.name})';
}

/// Persistence hook point for [AppSettings].
///
/// The app currently has no on-device settings storage wired up; this seam
/// keeps the notifier storage-agnostic so any backing store (a file, the
/// existing Isar database, etc.) can be plugged into [SettingsNotifier] later
/// without touching the UI layer.
abstract class SettingsPersistence {
  const SettingsPersistence();

  /// Returns previously stored settings, or null when nothing is stored yet.
  Future<AppSettings?> load();

  /// Persists the latest settings. Must never throw to the caller's face;
  /// failures are logged and ignored by [SettingsNotifier].
  Future<void> save(AppSettings settings);
}

/// Process-lifetime in-memory persistence (the default when nothing is
/// injected). Keeps the last committed snapshot available across notifier
/// rebuilds within a session.
class InMemorySettingsPersistence implements SettingsPersistence {
  AppSettings? _snapshot;

  @override
  Future<AppSettings?> load() async => _snapshot;

  @override
  Future<void> save(AppSettings settings) async => _snapshot = settings;
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, AppSettings>((
  ref,
) {
  return SettingsNotifier(persistence: InMemorySettingsPersistence());
});

/// Derived theme selection, watchable by the app root so a settings change is
/// applied immediately wherever `MaterialApp.themeMode` is defined.
final themeModeProvider = Provider<ThemeMode>(
  (ref) => ref.watch(settingsProvider.select((s) => s.themeMode)),
);

/// Effective brightness for the current selection given the platform
/// brightness (useful when [ThemeMode.system] is selected).
final resolvedBrightnessProvider = Provider<Brightness>((ref) {
  final mode = ref.watch(themeModeProvider);
  final platform =
      WidgetsBinding.instance.platformDispatcher.platformBrightness;
  switch (mode) {
    case ThemeMode.light:
      return Brightness.light;
    case ThemeMode.dark:
      return Brightness.dark;
    case ThemeMode.system:
      return platform;
  }
});

class SettingsNotifier extends StateNotifier<AppSettings> {
  SettingsNotifier({SettingsPersistence? persistence})
    : _persistence = persistence,
      super(const AppSettings()) {
    // A notifier built over a non-empty store IS an app restart: pull the
    // stored snapshot back in right away, otherwise the const defaults would
    // silently win and every persisted preference is lost on launch.
    unawaited(load());
  }

  final SettingsPersistence? _persistence;

  /// True once a mutation went through [_commit] in this session: a restore
  /// resolving later must never clobber what the user just changed.
  bool _hasUserMutation = false;

  /// True once the initial restore has been resolved (applied or skipped).
  bool _restoreApplied = false;

  /// Restores persisted settings (if any) without notifying when unchanged.
  /// Runs automatically at construction and is safe to call again: it never
  /// overwrites a real user change or a snapshot already applied.
  Future<void> load() async {
    final persistence = _persistence;
    if (persistence == null || _restoreApplied || _hasUserMutation) return;
    AppSettings? stored;
    try {
      stored = await persistence.load();
    } catch (error, stack) {
      // A store that cannot be read behaves like an empty one: keep defaults.
      // Without a log this looks exactly like a settings reset the user never
      // asked for, with nothing to point at.
      debugPrint('[Settings] Could not read persisted settings: $error');
      debugPrintStack(stackTrace: stack);
      _restoreApplied = true;
      return;
    }
    if (_restoreApplied || _hasUserMutation || !mounted) return;
    _restoreApplied = true;
    if (stored == null) return;
    // A corrupt/legacy document must not reach the scheduler or the picker:
    // clamp the interval on restore so a stored 0 or 9999 never disables
    // auto-scan or renders a nonsense label until the user fixes it manually.
    final repaired = stored.withClampedInterval();
    if (repaired != state) {
      state = repaired;
    }
  }

  void toggleAutoScan() =>
      _commit(state.copyWith(autoScanEnabled: !state.autoScanEnabled));

  void toggleOcrWifiOnly() =>
      _commit(state.copyWith(ocrOnWifiOnly: !state.ocrOnWifiOnly));

  /// Minimum and maximum accepted scan interval, in hours.
  static const int minScanIntervalHours = 1;
  static const int maxScanIntervalHours = 24 * 7;

  void setScanInterval(int hours) {
    final clamped = hours.clamp(minScanIntervalHours, maxScanIntervalHours);
    _commit(state.copyWith(scanIntervalHours: clamped));
  }

  /// Restores every preference to its shipped default.
  void resetToDefaults() => _commit(const AppSettings());

  void setThemeMode(ThemeMode mode) => _commit(state.copyWith(themeMode: mode));

  /// Replaces the persisted recent-search list, capped and de-duplicated by
  /// the caller.
  void setScreenshotSort(String sort) =>
      _commit(state.copyWith(screenshotSort: sort));

  void setRecentSearches(List<String> searches) => _commit(
    state.copyWith(
      recentSearches: List.unmodifiable(
        searches.take(AppSettings.maxRecentSearches),
      ),
    ),
  );

  /// The only path that mutates [state]: no-op on identical settings, so
  /// listeners fire only on a real change.
  void _commit(AppSettings next) {
    if (next == state) return;
    _hasUserMutation = true;
    state = next;
    final persistence = _persistence;
    if (persistence == null) return;
    try {
      unawaited(
        persistence.save(next).catchError((Object error, StackTrace stack) {
          // Persistence must never break the UI state update, but swallowing
          // the failure silently made a store that never writes look like a
          // working one until the next launch.
          debugPrint('[Settings] Could not persist settings: $error');
          debugPrintStack(stackTrace: stack);
        }),
      );
    } catch (error, stack) {
      // A store that throws SYNCHRONOUSLY must also not break the UI: this
      // runs straight inside a switch/radio tap handler, and the seam
      // contract promises failures are logged and ignored here. The previous
      // empty catch swallowed the error without the promised log line.
      debugPrint('[Settings] Could not start settings save: $error');
      debugPrintStack(stackTrace: stack);
    }
  }
}

/// Validation helpers for a settings document restored from storage.
extension AppSettingsRestore on AppSettings {
  /// True when every bound is satisfiable; a false result means the caller
  /// should fall back to defaults instead of clamping silently.
  bool get isRestorable =>
      scanIntervalHours >= 1 &&
      scanIntervalHours <= 168 &&
      scanIntervalHours == scanIntervalHours.round();

  /// The settings with any out-of-range field repaired, used after a partial
  /// restore so a corrupted value never reaches the scheduler.
  AppSettings get repaired =>
      copyWith(scanIntervalHours: scanIntervalHours.clamp(1, 168));

  /// Whether the OCR network policy differs from the shipped default.
  bool get usesCustomNetworkPolicy => ocrOnWifiOnly;
}
