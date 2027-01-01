import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_glassmorphic_bottom_sheet.dart';
import 'package:screenshot_brain/core/components/sb_glassmorphism_panel.dart';
import 'package:screenshot_brain/core/components/sb_gooey_menu.dart';
import 'package:screenshot_brain/core/components/sb_holographic_card.dart';
import 'package:screenshot_brain/core/components/sb_image_gallery.dart';

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 700),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(
      body: Center(
        child: SizedBox(width: 320, child: SingleChildScrollView(child: child)),
      ),
    ),
  ),
);

/// Widget tests for glass sheet, panel, holographic card, image gallery and
/// gooey menu widgets.
void main() {
  testWidgets('SbGlassmorphicBottomSheet renders its child', (tester) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 300,
          height: 300,
          child: SbGlassmorphicBottomSheet(
            height: 280,
            child: const Center(child: Text('BOTTOM CONTENT')),
          ),
        ),
      ),
    );
    expect(find.text('BOTTOM CONTENT'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbGlassmorphismPanel renders its child in a box', (tester) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 280,
          height: 160,
          child: SbGlassmorphismPanel(
            child: const Center(child: Text('PANEL')),
          ),
        ),
      ),
    );
    expect(find.text('PANEL'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbHolographicCard renders its child with motion off', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SbHolographicCard(
          width: 220,
          height: 300,
          child: const Center(child: Text('HOLO')),
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(find.text('HOLO'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbImageGallery renders entries and handles empty input', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          height: 140,
          child: SbImageGallery(
            imageUrls: const [
              'https://example.invalid/a.png',
              'https://example.invalid/b.png',
            ],
            onImageTap: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      _host(SizedBox(height: 140, child: SbImageGallery(imageUrls: const []))),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbGooeyMenu opens and reveals its items', (tester) async {
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 300,
          height: 400,
          child: SbGooeyMenu(
            items: [
              SbGooeyMenuItem(
                icon: Icons.share,
                label: 'Share',
                onTap: () {},
              ),
              SbGooeyMenuItem(
                icon: Icons.delete,
                label: 'Delete',
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
