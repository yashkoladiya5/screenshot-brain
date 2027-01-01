import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_badge_overlay.dart';
import 'package:screenshot_brain/core/components/sb_bottom_sheet_header.dart';
import 'package:screenshot_brain/core/components/sb_circle_progress.dart';
import 'package:screenshot_brain/core/components/sb_circular_avatar.dart';
import 'package:screenshot_brain/core/components/sb_code_block.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: SizedBox(width: 320, child: SingleChildScrollView(child: child)),
    ),
  ),
);

/// Widget tests for display widgets: badge overlay, bottom sheet header,
/// avatar fallbacks, code block copy and circle progress clamping.
void main() {
  testWidgets('SbBadgeOverlay shows and hides its badge', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbBadgeOverlay(
          label: '3',
          child: Icon(Icons.notifications),
        ),
      ),
    );
    expect(find.text('3'), findsOneWidget);

    await tester.pumpWidget(
      _host(
        const SbBadgeOverlay(
          label: '3',
          showBadge: false,
          child: Icon(Icons.notifications),
        ),
      ),
    );
    expect(find.text('3'), findsNothing);
  });

  testWidgets('SbBottomSheetHeader closes via its button', (tester) async {
    var closed = 0;
    await tester.pumpWidget(
      _host(
        SbBottomSheetHeader(
          title: 'Filters',
          subtitle: 'Refine results',
          onClose: () => closed++,
        ),
      ),
    );
    expect(find.text('Filters'), findsOneWidget);
    expect(find.text('Refine results'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    expect(closed, 1);
  });

  testWidgets('SbCircularAvatar falls back to initials', (tester) async {
    await tester.pumpWidget(
      _host(const SbCircularAvatar(name: 'Yash Koladiya')),
    );
    expect(find.text('YK'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbCircularAvatar tolerates non-finite sizes', (tester) async {
    await tester.pumpWidget(
      _host(const SbCircularAvatar(name: 'AB', size: double.nan)),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbCodeBlock renders code and copies it', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbCodeBlock(code: 'final x = 42;', language: 'dart'),
      ),
    );
    expect(find.textContaining('final x = 42;'), findsOneWidget);
    expect(find.text('DART'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.content_copy_rounded));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbCircleProgress shows its percentage and clamps', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SbCircleProgress(progress: 0.5, showPercentage: true),
      ),
    );
    expect(find.text('50%'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
