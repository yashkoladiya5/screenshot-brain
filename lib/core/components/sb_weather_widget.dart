import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// Condition an [SbWeatherWidget] renders: which background color and
/// status icon it uses.
enum SbWeatherType {
  /// Sunny: orange background and sun icon.
  sunny,

  /// Cloudy: blue-grey background and cloud icon.
  cloudy,

  /// Rainy: blue background and water-drop icon.
  rainy,

  /// Stormy: indigo background and thunderstorm icon.
  stormy,

  /// Snowy: light blue background and snowflake icon.
  snowy,
}

/// A weather summary card: [locationName] and a two-line [description] over
/// a [weatherType]-colored rounded backdrop with a soft glow shadow and a
/// 150 px decorative icon at 15% ink in the top-right corner, followed by
/// the large [currentTemp] and a high/low row.
///
/// Ink is chosen from the background's luminance — black87 on the light
/// snowy card, white on the others — with secondary text at 75% alpha.
/// The temperature and the description scale down to fit narrow cards, and
/// the description's text scale is capped at 1.2. There is no semantics
/// wrapper; the text fields are read directly.
class SbWeatherWidget extends StatelessWidget {
  /// City or place name shown in bold title-large.
  final String locationName;

  /// Current temperature in degrees; rendered as "N°".
  final int currentTemp;

  /// Daily high temperature; rendered as "H:N°".
  final int highTemp;

  /// Daily low temperature; rendered as "L:N°".
  final int lowTemp;

  /// Condition driving the background color and both status icons.
  final SbWeatherType weatherType;

  /// Short condition text under the location, clamped to two lines.
  final String description;

  const SbWeatherWidget({
    super.key,
    required this.locationName,
    required this.currentTemp,
    required this.highTemp,
    required this.lowTemp,
    required this.weatherType,
    required this.description,
  });

  Color _getBgColor() {
    switch (weatherType) {
      case SbWeatherType.sunny:
        return Colors.orange.shade400;
      case SbWeatherType.cloudy:
        return Colors.blueGrey.shade400;
      case SbWeatherType.rainy:
        return Colors.blue.shade600;
      case SbWeatherType.stormy:
        return Colors.indigo.shade800;
      case SbWeatherType.snowy:
        return Colors.lightBlue.shade200;
    }
  }

  IconData _getIcon() {
    switch (weatherType) {
      case SbWeatherType.sunny:
        return Icons.wb_sunny_rounded;
      case SbWeatherType.cloudy:
        return Icons.cloud_rounded;
      case SbWeatherType.rainy:
        return Icons.water_drop_rounded;
      case SbWeatherType.stormy:
        return Icons.thunderstorm_rounded;
      case SbWeatherType.snowy:
        return Icons.ac_unit_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bgColor = _getBgColor();
    // White text on the pale snowy background failed contrast; resolve the
    // ink from the actual card colour.
    final ink = bgColor.computeLuminance() > 0.5
        ? Colors.black87
        : Colors.white;
    final mutedInk = ink.withValues(alpha: 0.75);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(SBSpacing.xl),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(SBRadius.xl),
        boxShadow: [
          BoxShadow(
            color: bgColor.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Background abstract icon
          Positioned(
            right: -20,
            top: -20,
            child: Icon(
              _getIcon(),
              size: 150,
              color: ink.withValues(alpha: 0.15),
            ),
          ),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          locationName,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: ink,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textScaler: MediaQuery.textScalerOf(
                            context,
                          ).clamp(maxScaleFactor: 1.2),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: mutedInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(_getIcon(), color: ink, size: 40),
                ],
              ),
              const SizedBox(height: SBSpacing.xxl),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$currentTemp°',
                        style: theme.textTheme.displayLarge?.copyWith(
                          color: ink,
                          fontWeight: FontWeight.w900,
                          height: 1.0,
                        ),
                      ),
                    ),
                  ),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'H:$highTemp°',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: ink,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: SBSpacing.md),
                            Text(
                              'L:$lowTemp°',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: mutedInk,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
