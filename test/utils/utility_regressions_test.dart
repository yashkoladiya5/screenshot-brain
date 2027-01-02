import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/utils/date_utils.dart';
import 'package:screenshot_brain/core/utils/double_extensions.dart';
import 'package:screenshot_brain/core/utils/list_extensions.dart';
import 'package:screenshot_brain/core/utils/map_extensions.dart';
import 'package:screenshot_brain/core/utils/num_extensions.dart';
import 'package:screenshot_brain/core/utils/string_extensions.dart';

/// Regression guards for utility edge cases: year-boundary month arithmetic,
/// non-finite money formatting, surrogate-safe snippets and collection guards
/// (non-finite shares, empty chunking, deterministic value ties).
void main() {
  group('month arithmetic across year boundaries', () {
    test('subtracting a month from January rolls back a year', () {
      final result = DateUtils.subtractMonths(DateTime(2025, 1, 15), 1);
      expect(result.year, 2024);
      expect(result.month, 12);
      expect(result.day, 15);
    });

    test('month-end clamping still applies when rolling back', () {
      final result = DateUtils.addMonths(DateTime(2025, 1, 31), -1);
      expect(result.year, 2024);
      expect(result.month, 12);
      expect(result.day, 31);

      final february = DateUtils.addMonths(DateTime(2025, 3, 31), -1);
      expect(february.month, 2);
      expect(february.day, 28);
    });

    test('recentMonths from January stays in the previous year', () {
      final months = DateUtils.recentMonths(DateTime(2025, 1, 20), count: 3);
      expect(months.map((m) => DateUtils.monthKey(m)), [
        '2025-01',
        '2024-12',
        '2024-11',
      ]);
    });

    test('time of day is preserved when offsetting months', () {
      final result = DateUtils.addMonths(
        DateTime(2025, 1, 31, 13, 45, 12, 500, 250),
        -1,
      );
      expect(result.hour, 13);
      expect(result.minute, 45);
      expect(result.second, 12);
      expect(result.millisecond, 500);
      expect(result.microsecond, 250);
    });
  });

  group('non-finite money formatting', () {
    test('NaN and infinity render as zero instead of NaN', () {
      expect(double.nan.toCurrencyString(), isNot(contains('NaN')));
      expect(double.infinity.toCurrencyString(), isNot(contains('Infinity')));
      expect(double.nan.toCompactCurrency(), isNot(contains('NaN')));
      expect(double.nan.toMaxDecimals(2), '0');
      expect(double.nan.toCurrency('\$'), isNot(contains('NaN')));
    });
  });

  group('snippet boundaries', () {
    test('snippetAround never splits a surrogate pair', () {
      final source = 'aaaa\u{1F44D}xbbbb';
      final snippet = source.snippetAround('x', maxChars: 3);
      expect(snippet.contains('\u{1F44D}'), isTrue);
      expect(snippet.contains('x'), isTrue);
      for (var i = 0; i < snippet.length; i++) {
        final unit = snippet.codeUnitAt(i);
        final isLead = (unit & 0xFC00) == 0xD800;
        final isTrail = (unit & 0xFC00) == 0xDC00;
        if (isLead) {
          expect(i + 1 < snippet.length, isTrue);
          expect((snippet.codeUnitAt(i + 1) & 0xFC00) == 0xDC00, isTrue);
        }
        if (isTrail) {
          expect(i > 0, isTrue);
          expect((snippet.codeUnitAt(i - 1) & 0xFC00) == 0xD800, isTrue);
        }
      }
    });

    test('a non-positive snippet budget is empty', () {
      expect('some text'.snippetAround('text', maxChars: 0), '');
    });
  });

  group('collection guards', () {
    test('sharesOf folds a non-finite total to zeros', () {
      expect([1, 2].sharesOf(double.nan), [0.0, 0.0]);
      expect([1, double.nan].sharesOf(10), [0.1, 0.0]);
    });

    test('chunking an empty list yields no pages', () {
      expect(<int>[].chunk(4), isEmpty);
    });

    test('normalized keeps flat charts flat instead of dividing by zero', () {
      expect([7, 7, 7].normalized(), [0.0, 0.0, 0.0]);
      expect(<int>[].normalized(), isEmpty);
    });

    test('normalized folds non-finite entries instead of emitting NaN', () {
      final values = [10.0, double.nan, 30.0].normalized();
      expect(values[0], 0.0);
      expect(values[1], 0.0);
      expect(values[2], 1.0);
      expect(
        [double.nan, double.infinity].normalized(),
        [0.0, 0.0],
      );
    });

    test('sortByValue breaks value ties deterministically by key', () {
      final sorted = {'b': 1, 'a': 1, 'c': 2}.sortByValue(descending: true);
      expect(sorted.keys.toList(), ['c', 'a', 'b']);
    });
  });
}
