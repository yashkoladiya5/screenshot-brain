import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_flip_clock.dart';
import 'package:screenshot_brain/core/components/sb_floating_action_menu.dart';
import 'package:screenshot_brain/core/components/sb_image_view.dart';
import 'package:screenshot_brain/core/components/sb_info_row.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: SizedBox(width: 320, child: SingleChildScrollView(child: child)),
    ),
  ),
);

/// Widget tests for flip clock digit, floating action menu, info row and image
/// view rendering.
void main() {
  testWidgets('SbFlipClockDigit renders each digit value', (tester) async {
    for (final value in [0, 3, 9]) {
      await tester.pumpWidget(_host(SbFlipClockDigit(value: value)));
      await tester.pump();
      expect(find.text('$value'), findsWidgets);
      expect(tester.takeException(), isNull, reason: 'digit $value');
    }
  });

  testWidgets('SbFloatingActionMenu expands and fires item actions', (
    tester,
  ) async {
    var tapped = 0;
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 300,
          height: 400,
          child: SbFloatingActionMenu(
            items: [
              SbFloatingActionMenuItem(
                icon: Icons.share,
                label: 'Share',
                onTap: () => tapped++,
              ),
              SbFloatingActionMenuItem(
                icon: Icons.delete,
                label: 'Delete',
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.share), findsOneWidget);
    await tester.tap(find.byIcon(Icons.share));
    await tester.pumpAndSettle();
    expect(tapped, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbInfoRow shows label and value', (tester) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 300,
          child: SbInfoRow(label: 'Merchant', value: 'Blue Tokai'),
        ),
      ),
    );
    expect(find.text('Merchant'), findsOneWidget);
    expect(find.text('Blue Tokai'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbImageView renders with semantics and no crash on load', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 200,
          height: 150,
          child: SbImageView(
            url: 'https://example.invalid/pic.png',
            semanticLabel: 'Receipt photo',
          ),
        ),
      ),
    );
    await tester.pump();
    expect(
      find.bySemanticsLabel(RegExp('Receipt photo')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
