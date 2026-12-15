import 'package:flutter/material.dart';

class SbSwitchAlt extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color? activeColor;
  final Color? inactiveColor;
  final double width;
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
