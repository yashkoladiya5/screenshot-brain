import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_glass_bottom_sheet.dart';
import 'package:screenshot_brain/core/components/sb_glass_morph_card.dart';
import 'package:screenshot_brain/core/components/sb_glassmorphism_card.dart';
import 'package:screenshot_brain/core/components/sb_tooltip.dart';
import 'package:screenshot_brain/core/components/sb_weather_widget.dart';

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

/// Widget tests for tooltip, weather widget and glass sheet/card panels.
void main() {
  testWidgets('SbTooltip shows its message on long press', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        SbTooltip(
          message: 'Scan receipts',
          semanticLabel: 'Scan receipts help',
          child: const Icon(Icons.help_outline),
        ),
      ),
    );
    expect(
      find.bySemanticsLabel(RegExp('Scan receipts help')),
      findsOneWidget,
    );
    await tester.longPress(find.byIcon(Icons.help_outline));
    await tester.pumpAndSettle();
    expect(find.text('Scan receipts'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('SbWeatherWidget renders every weather type', (tester) async {
    for (final type in SbWeatherType.values) {
      await tester.pumpWidget(
        _host(
          const SbWeatherWidget(
            locationName: 'Mumbai',
            currentTemp: 31,
            highTemp: 34,
            lowTemp: 26,
            weatherType: SbWeatherType.sunny,
            description: 'Clear skies',
          ),
        ),
      );
      // Rebuild with the loop's type via a fresh pump each iteration.
      await tester.pumpWidget(
        _host(
          SbWeatherWidget(
            locationName: 'Mumbai',
            currentTemp: 31,
            highTemp: 34,
            lowTemp: 26,
            weatherType: type,
            description: 'Clear skies',
          ),
        ),
      );
      expect(find.text('Mumbai'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'type $type');
    }
  });

  testWidgets('SbGlassBottomSheet renders its child', (tester) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 300,
          height: 180,
          child: SbGlassBottomSheet(
            child: Center(child: Text('SHEET BODY')),
          ),
        ),
      ),
    );
    expect(find.text('SHEET BODY'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbGlassMorphCard renders its child', (tester) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 280,
          height: 160,
          child: SbGlassMorphCard(child: Center(child: Text('MORPH'))),
        ),
      ),
    );
    expect(find.text('MORPH'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SbGlassmorphismCard renders its child', (tester) async {
    await tester.pumpWidget(
      _host(
        const SizedBox(
          width: 280,
          height: 160,
          child: SbGlassmorphismCard(child: Center(child: Text('FROST'))),
        ),
      ),
    );
    expect(find.text('FROST'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
