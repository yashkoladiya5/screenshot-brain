import 'package:flutter/material.dart';
import '../theme/theme_extensions.dart';

/// Presence states represented by [SbStatusDot].
enum SbStatusDotState {
  /// Reachable and active; painted with the success color and a soft glow.
  online,

  /// Not connected; painted with a muted outline color and no glow.
  offline,

  /// Present but idle; painted with the warning color.
  away,

  /// Occupied or unavailable; painted with the error color.
  busy,
}

/// A small colored circle indicating a presence [state], with an optional
/// border that matches the scaffold background so the dot reads cleanly on
/// top of avatars or list tiles.
///
/// The color animates over 300 ms when [state] changes (instantly when the
/// platform requests reduced motion), the whole dot is exposed to
/// screen readers with the state name as its label, and a negative [size]
/// is treated as `0` rather than crashing the layout.
class SbStatusDot extends StatelessWidget {
  /// The presence state that decides the dot's color.
  final SbStatusDotState state;

  /// The diameter of the dot in logical pixels; defaults to `12`.
  final double size;

  /// Whether to paint a border ring in the scaffold background color, which
  /// separates the dot from the content behind it.
  final bool showBorder;

  const SbStatusDot({
    super.key,
    required this.state,
    this.size = 12.0,
    this.showBorder = true,
  });

  Color _getColor(BuildContext context, ColorScheme colorScheme) {
    switch (state) {
      case SbStatusDotState.online:
        return context.sbSuccess;
      case SbStatusDotState.offline:
        return colorScheme.outlineVariant;
      case SbStatusDotState.away:
        return context.sbWarning;
      case SbStatusDotState.busy:
        return colorScheme.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final color = _getColor(context, colorScheme);
    // The < 0 guard let NaN through (NaN < 0 is false) into the dot box and
    // its border width; require a finite, positive value.
    final dotSize = size.isFinite && size > 0 ? size : 0.0;
    final duration = MediaQuery.maybeDisableAnimationsOf(context) ?? false
        ? Duration.zero
        : const Duration(milliseconds: 300);

    return Semantics(
      label: state.name,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeInOut,
        width: dotSize,
        height: dotSize,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: showBorder
              ? Border.all(
                  color: theme.scaffoldBackgroundColor,
                  width: dotSize * 0.15, // Dynamic border width based on size
                )
              : null,
          boxShadow: [
            if (state == SbStatusDotState.online)
              BoxShadow(
                color: color.withValues(alpha: 0.4),
                blurRadius: 4,
                spreadRadius: 1,
              ),
          ],
        ),
      ),
    );
  }
}
