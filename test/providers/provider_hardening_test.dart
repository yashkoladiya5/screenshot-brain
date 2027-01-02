import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/features/home/providers/home_provider.dart';
import 'package:screenshot_brain/features/screenshots/providers/screenshot_provider.dart';
import 'package:screenshot_brain/features/search/providers/search_provider.dart';
import 'package:screenshot_brain/features/settings/providers/settings_provider.dart';

/// Hardening tests across providers: search token de-duplication and
/// budgets, settings copy grammar, scan outcome summaries and non-finite-safe
/// home stats.
void main() {
  group('search provider guards', () {
    test('duplicate query tokens are scored once', () {
      expect(searchTokens('otp otp  payment'), ['otp', 'payment']);
    });

    test(
      'a negative suggestion budget yields no chips instead of throwing',
      () {
        expect(
          filterSuggestions('', defaultSearchSuggestions, limit: -3),
          isEmpty,
        );
        expect(
          filterSuggestions('amazon', defaultSearchSuggestions, limit: 0),
          isEmpty,
        );
      },
    );
  });

  group('settings copy', () {
    test('a one-day interval is grammatical', () {
      expect(
        const AppSettings(scanIntervalHours: 25).scanIntervalLabel,
        'Every day',
      );
      expect(
        const AppSettings(scanIntervalHours: 48).scanIntervalLabel,
        'Every 2 days',
      );
    });
  });

  group('scan outcome summary', () {
    test('a retry-only pass deferred for Wi-Fi is not reported as empty', () {
      const outcome = ScanOutcome(deferred: 3);
      expect(outcome.summary, contains('waiting for Wi-Fi'));
      expect(outcome.summary, isNot(contains('No new screenshots')));
    });

    test('a truly empty pass still reports no new screenshots', () {
      expect(const ScanOutcome().summary, 'No new screenshots found.');
    });

    test('a retry-only pass with failures is not reported as empty', () {
      const outcome = ScanOutcome(failures: 1);
      expect(outcome.summary, 'Scan finished: 1 failed.');
      expect(outcome.summary, isNot('No new screenshots found.'));
    });
  });

  group('home stats guards', () {
    test('non-finite totals never leak NaN into averages or shares', () {
      const stats = HomeStats(
        screenshotCount: 1,
        expenseCount: 2,
        unprocessedCount: 0,
        totalExpenses: double.infinity,
        monthlyExpenses: 10,
        recentExpenses: [],
      );
      expect(stats.averageExpense, 0);
      expect(stats.monthlyShare, 0);
      expect(stats.categoryShares, isEmpty);
      expect(stats.categoryRatios, isEmpty);
    });
  });

  test('theme labels stay stable for every mode', () {
    expect(const AppSettings(themeMode: ThemeMode.dark).themeModeLabel, 'Dark');
    expect(
      const AppSettings(themeMode: ThemeMode.system).themeModeLabel,
      'System',
    );
  });
}
