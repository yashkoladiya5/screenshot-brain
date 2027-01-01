import 'package:flutter/material.dart';

/// A custom pill switch: a rounded track that fills with [activeColor]
/// when on and slides a white, shadowed thumb across over 250 ms with an
/// ease-in-out curve (instant under reduced motion), padding the hit area
/// vertically to reach a comfortable touch target.
///
/// Tapping calls [onChanged] with the inverted [value] — the host owns the
/// state. [enabled] false dims the control to 50% and drops the tap action
/// (semantics included). Non-finite or non-positive [width] falls back to 50;
/// a non-finite or sub-16 [height] falls back to 28 and the thumb is
/// (height - 8) px clamped to 4..height, so the geometry can never invert.
/// Colors default to the theme's primary and surface container. Announced
/// as a toggled/untoggled button labelled [semanticLabel] (default
/// "Toggle").
class SbSwitchAlt extends StatelessWidget {
  /// The current on/off state, owned by the host.
  final bool value;

  /// Called with the new state when the switch is tapped.
  final ValueChanged<bool> onChanged;

  /// Color of the track when on; defaults to the theme's primary.
  final Color? activeColor;

  /// Color of the track when off; defaults to the surface container.
  final Color? inactiveColor;

  /// Width of the track; defaults to 50.
  final double width;

  /// Height of the track; defaults to 28 and floors at 16.
  final double height;

  /// Accessibility label; defaults to `Toggle`.
  final String? semanticLabel;

  /// Disables taps and dims the track.
  final bool enabled;

  const SbSwitchAlt({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor,
    this.inactiveColor,
    this.width = 50.0,
    this.height = 28.0,
    this.semanticLabel,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final active = activeColor ?? colorScheme.primary;
    final inactive = inactiveColor ?? colorScheme.surfaceContainerHighest;

    // Non-finite or tiny dimensions produced a negative thumb and an
    // invalid Container size; keep the geometry sane. The track is floored
    // at 16px so the thumb clamp bounds can never invert.
    final trackWidth = width.isFinite && width > 0 ? width : 50.0;
    final trackHeight = height.isFinite && height >= 16 ? height : 28.0;
    final thumbSize = (trackHeight - 8.0).clamp(4.0, trackHeight);
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final Duration motionDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 250);

    return Semantics(
      button: true,
      toggled: value,
      enabled: enabled,
      label: semanticLabel ?? 'Toggle',
      onTap: enabled ? () => onChanged(!value) : null,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: enabled ? () => onChanged(!value) : null,
        behavior: HitTestBehavior.opaque,
        child: Opacity(
          opacity: enabled ? 1 : 0.5,
          // The 50x28 track is below the 44px touch-target minimum; the
          // extra vertical padding enlarges the tappable area without
          // changing the track itself.
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: AnimatedContainer(
              duration: motionDuration,
              curve: Curves.easeInOut,
              width: trackWidth,
              height: trackHeight,
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              decoration: BoxDecoration(
                color: value ? active : inactive,
                borderRadius: BorderRadius.circular(height / 2),
              ),
              child: AnimatedAlign(
                duration: motionDuration,
                curve: Curves.easeInOut,
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: thumbSize,
                  height: thumbSize,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 4.0,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
