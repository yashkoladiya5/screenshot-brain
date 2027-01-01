import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/features/settings/providers/database_diagnostics_provider.dart';

/// Tests for [DatabaseDiagnostics]: pluralized count summaries and the
/// not-opened-yet state.
void main() {
  group('DatabaseDiagnostics.label', () {
    test('summarizes counts with correct pluralization', () {
      expect(
        const DatabaseDiagnostics(
          initialized: true,
          screenshotCount: 1,
          expenseCount: 1,
        ).label,
        'Isar · 1 screenshot · 1 expense',
      );
      expect(
        const DatabaseDiagnostics(
          initialized: true,
          screenshotCount: 12,
          expenseCount: 3,
        ).label,
        'Isar · 12 screenshots · 3 expenses',
      );
    });

    test('flags a database that has not opened yet', () {
      expect(
        const DatabaseDiagnostics(
          initialized: false,
          screenshotCount: 0,
          expenseCount: 0,
        ).label,
        'Local database not opened yet',
      );
    });
  });
}
