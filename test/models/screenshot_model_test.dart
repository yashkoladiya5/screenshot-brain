import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/shared/models/screenshot_model.dart';

ScreenshotModel _model({
  int id = 1,
  String? category,
  bool processed = false,
  DateTime? createdAt,
}) => ScreenshotModel()
  ..id = id
  ..filePath = '/tmp/shot_$id.png'
  ..extractedText = 'text'
  ..category = category
  ..isProcessed = processed
  ..createdAt = createdAt ?? DateTime(2025, 6, 18, 9);

/// Tests for [ScreenshotModel]: processing/display flags and fallbacks,
/// same-day comparison and the deterministic newest-first batch selection.
void main() {
  group('ScreenshotModel', () {
    test('needsProcessing mirrors the processed flag', () {
      expect(_model(processed: false).needsProcessing, isTrue);
      expect(_model(processed: true).needsProcessing, isFalse);
    });

    test('displayCategory trims, and falls back to Uncategorized', () {
      expect(_model(category: '  Bills  ').displayCategory, 'Bills');
      expect(_model(category: '   ').displayCategory, 'Uncategorized');
      expect(_model(category: null).displayCategory, 'Uncategorized');
    });

    test('isOnSameDayAs compares the calendar day only', () {
      final model = _model(createdAt: DateTime(2025, 6, 18, 23, 59));
      expect(model.isOnSameDayAs(DateTime(2025, 6, 18, 0, 1)), isTrue);
      expect(model.isOnSameDayAs(DateTime(2025, 6, 19, 0, 1)), isFalse);
      expect(model.isOnSameDayAs(DateTime(2025, 7, 18)), isFalse);
    });
  });

  group('ScreenshotModelBatch.newest', () {
    test('returns null for an empty batch', () {
      expect(<ScreenshotModel>[].newest, isNull);
    });

    test('picks the latest capture time', () {
      final older = _model(id: 1, createdAt: DateTime(2025, 1, 1));
      final newer = _model(id: 2, createdAt: DateTime(2025, 1, 2));
      expect([older, newer].newest, same(newer));
      expect([newer, older].newest, same(newer));
    });

    test('breaks identical timestamps by the higher id', () {
      final ts = DateTime(2025, 1, 1, 12);
      final lower = _model(id: 3, createdAt: ts);
      final higher = _model(id: 8, createdAt: ts);
      expect([lower, higher].newest, same(higher));
      expect([higher, lower].newest, same(higher));
    });
  });
}
