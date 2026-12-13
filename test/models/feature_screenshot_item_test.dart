import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/utils/date_extensions.dart';
import 'package:screenshot_brain/features/screenshots/models/screenshot_item.dart';

/// Covers the view model the screenshot list and detail screens render (the
/// `features/screenshots` copy of `ScreenshotItem`), not the shared one.
ScreenshotItem _item({String? category, required DateTime createdAt}) =>
    ScreenshotItem(
      id: 1,
      filePath: '/tmp/1.png',
      category: category,
      createdAt: createdAt,
    );

void main() {
  group('copyWith', () {
    test('null arguments keep the existing values', () {
      final item = ScreenshotItem(
        id: 2,
        filePath: '/tmp/a.png',
        thumbnailPath: '/tmp/a_thumb.png',
        extractedText: 'text',
        category: 'Bills',
        createdAt: DateTime.utc(2025, 1, 2),
        fileSize: 100,
        isProcessed: true,
        isExpense: true,
      );
      final copy = item.copyWith();
      expect(copy.thumbnailPath, '/tmp/a_thumb.png');
      expect(copy.extractedText, 'text');
      expect(copy.category, 'Bills');
      expect(copy.fileSize, 100);
    });

    test('clear flags remove nullable fields without touching others', () {
      final item = ScreenshotItem(
        id: 2,
        filePath: '/tmp/a.png',
        thumbnailPath: '/tmp/a_thumb.png',
        extractedText: 'text',
        category: 'Bills',
        createdAt: DateTime.utc(2025, 1, 2),
        fileSize: 100,
        isProcessed: true,
        isExpense: true,
      );
      final copy = item.copyWith(
        clearThumbnailPath: true,
        clearExtractedText: true,
        clearCategory: true,
        clearFileSize: true,
      );
      expect(copy.thumbnailPath, isNull);
      expect(copy.extractedText, isNull);
      expect(copy.category, isNull);
      expect(copy.fileSize, isNull);
      expect(copy.filePath, '/tmp/a.png');
      expect(copy.isProcessed, isTrue);
      expect(copy.isExpense, isTrue);
    });
  });

  final now = DateTime.now();
  final startOfToday = DateTime(now.year, now.month, now.day);

  group('dateDisplay', () {
    test('a capture taken minutes ago reads Today', () {
      expect(
        _item(createdAt: now.subtract(const Duration(minutes: 5))).dateDisplay,
        'Today',
      );
    });

    test('a capture from before midnight reads Yesterday, not Today', () {
      // 23:59 the previous day is one calendar day back, but only minutes or
      // hours have elapsed, so the old elapsed-24h-block math (`difference`
      // .inDays) labelled it 'Today' for the whole of today.
      final lateLastNight = startOfToday.subtract(const Duration(minutes: 1));
      expect(_item(createdAt: lateLastNight).dateDisplay, 'Yesterday');
    });

    test('a future timestamp never renders a negative day count', () {
      // A screenshot restored from a backup with a skewed clock used to fall
      // through both equality checks and print '-2 days ago'.
      final twoDaysAhead = startOfToday.add(const Duration(days: 2));
      expect(_item(createdAt: twoDaysAhead).dateDisplay, 'Today');
    });

    test('walks the day window and switches to the numeric date at a week', () {
      final fourDaysAgo = startOfToday.subtract(const Duration(days: 4));
      expect(_item(createdAt: fourDaysAgo).dateDisplay, '4 days ago');

      final weekAgo = startOfToday.subtract(const Duration(days: 7));
      expect(
        weekAgo.dayOffsetFrom(DateTime.now()),
        -7,
        reason: 'fixture must sit exactly seven calendar days back',
      );
      expect(
        _item(createdAt: weekAgo).dateDisplay,
        '${weekAgo.day}/${weekAgo.month}/${weekAgo.year}',
      );
    });
  });

  group('value equality and size formatting', () {
    ScreenshotItem full({String? text, int? size}) => ScreenshotItem(
      id: 1,
      filePath: '/tmp/1.png',
      thumbnailPath: '/tmp/1_thumb.png',
      extractedText: text ?? 'Uber 143',
      category: 'Travel',
      createdAt: DateTime.utc(2025, 1, 2),
      fileSize: size ?? 2048,
      isProcessed: true,
    );

    test('OCR text and size participate in equality', () {
      expect(full(), full());
      expect(full().hashCode, full().hashCode);
      expect(full(text: 'Uber 143') == full(text: 'Uber 144'), isFalse);
      expect(full(size: 2048) == full(size: 4096), isFalse);
    });

    test('small and large sizes use the shared readable formatter', () {
      expect(full(size: 512).fileSizeDisplay, '512.0 B');
      expect(full(size: 1024).fileSizeDisplay, '1.0 KB');
      expect(
        ScreenshotItem(
          id: 1,
          filePath: '/tmp/1.png',
          createdAt: DateTime.utc(2025),
        ).fileSizeDisplay,
        isNull,
      );
    });
  });

  group('categoryDisplay', () {
    test(
      'falls back to the placeholder for null, empty and blank categories',
      () {
        expect(
          _item(category: null, createdAt: now).categoryDisplay,
          'Uncategorized',
        );
        expect(
          _item(category: '', createdAt: now).categoryDisplay,
          'Uncategorized',
        );
        expect(
          _item(category: '   ', createdAt: now).categoryDisplay,
          'Uncategorized',
        );
      },
    );

    test(
      'trims padded categories so the badge matches the analytics bucket',
      () {
        expect(
          _item(category: '  Bills  ', createdAt: now).categoryDisplay,
          'Bills',
        );
      },
    );
  });

  group('ScreenshotStatusFilter', () {
    test('matches all, processed and pending rows', () {
      expect(ScreenshotStatusFilter.all.matches(isProcessed: true), isTrue);
      expect(ScreenshotStatusFilter.all.matches(isProcessed: false), isTrue);
      expect(
        ScreenshotStatusFilter.processed.matches(isProcessed: true),
        isTrue,
      );
      expect(
        ScreenshotStatusFilter.processed.matches(isProcessed: false),
        isFalse,
      );
      expect(
        ScreenshotStatusFilter.pending.matches(isProcessed: false),
        isTrue,
      );
      expect(
        ScreenshotStatusFilter.pending.matches(isProcessed: true),
        isFalse,
      );
    });
  });

  group('sortScreenshotItems', () {
    ScreenshotItem row(int id, DateTime createdAt, {int? fileSize}) =>
        ScreenshotItem(
          id: id,
          filePath: '/tmp/$id.png',
          createdAt: createdAt,
          fileSize: fileSize,
        );

    final first = row(1, DateTime.utc(2025, 1, 1), fileSize: 100);
    final second = row(2, DateTime.utc(2025, 2, 1), fileSize: 300);
    final third = row(3, DateTime.utc(2025, 3, 1), fileSize: 200);

    test('newest and oldest order by capture time', () {
      expect(
        sortScreenshotItems([
          second,
          third,
          first,
        ], ScreenshotSortOrder.newest).map((e) => e.id),
        [3, 2, 1],
      );
      expect(
        sortScreenshotItems([
          second,
          third,
          first,
        ], ScreenshotSortOrder.oldest).map((e) => e.id),
        [1, 2, 3],
      );
    });

    test('size orders put the largest and smallest rows first', () {
      expect(
        sortScreenshotItems([
          first,
          second,
          third,
        ], ScreenshotSortOrder.largest).map((e) => e.id),
        [2, 3, 1],
      );
      expect(
        sortScreenshotItems([
          first,
          second,
          third,
        ], ScreenshotSortOrder.smallest).map((e) => e.id),
        [1, 3, 2],
      );
    });

    test('ties break on id instead of leaving input order', () {
      final a = row(1, DateTime.utc(2025, 1, 1), fileSize: 100);
      final b = row(2, DateTime.utc(2025, 1, 1), fileSize: 100);
      expect(
        sortScreenshotItems([
          b,
          a,
        ], ScreenshotSortOrder.newest).map((e) => e.id),
        [2, 1],
      );
      expect(
        sortScreenshotItems([
          b,
          a,
        ], ScreenshotSortOrder.oldest).map((e) => e.id),
        [1, 2],
      );
    });
  });
}
