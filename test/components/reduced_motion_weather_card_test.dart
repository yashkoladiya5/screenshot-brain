import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_brain/core/components/sb_animated_weather_card.dart';

Widget _host(Widget child, {required bool disableAnimations}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(400, 400),
      disableAnimations: disableAnimations,
    ),
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets('SbAnimatedWeatherCard freezes with motion off', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedWeatherCard(weatherType: SbWeatherType.sunny),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('SbAnimatedWeatherCard animates with motion on', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedWeatherCard(weatherType: SbWeatherType.rainy),
        disableAnimations: false,
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    expect(tester.binding.hasScheduledFrame, isTrue);
  });

  testWidgets('SbAnimatedWeatherCard shows its location', (tester) async {
    await tester.pumpWidget(
      _host(
        const SbAnimatedWeatherCard(weatherType: SbWeatherType.cloudy),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('San Francisco'), findsOneWidget);
  });
}
