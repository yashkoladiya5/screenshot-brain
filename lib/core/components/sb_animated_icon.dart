import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// An [Icon] that pops — scales back in via an [AnimatedSwitcher] with an
/// overshoot curve — whenever [isSelected] flips, e.g. to acknowledge a
/// tap on a like or bookmark control.
///
/// The icon is keyed on [isSelected], so toggling the state re-enters the
/// switcher and replays the scale-in even though the glyph itself is
/// unchanged; under reduced motion the swap is instant, and a negative
/// [duration] is treated as zero. The widget is exposed to screen readers
/// as a selected button.
class SbAnimatedIcon extends StatelessWidget {
  /// The icon to display.
  final IconData icon;

  /// Whether the icon is selected; flipping it triggers the pop animation.
  final bool isSelected;

  /// The icon's color; defaults to the ambient text color.
  final Color? color;

  /// The icon's size; defaults to the surrounding text style's size.
  final double? size;

  /// The pop animation's length; defaults to 300 ms. Negative values are
  /// treated as zero.
  final Duration duration;

  /// The animation's curve; defaults to [Curves.easeInOutBack] for the
  /// overshoot.
  final Curve curve;

  /// Accessibility label; defaults to the selected state wording.
  final String? semanticLabel;

  const SbAnimatedIcon({
    super.key,
    required this.icon,
    required this.isSelected,
    this.color,
    this.size,
    this.duration = SBAnimations.slow,
    this.curve = Curves.easeInOutBack,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    // Motion-reduced settings get an instant swap instead of a pop.
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final effectiveDuration = reduceMotion
        ? Duration.zero
        : (duration.isNegative ? Duration.zero : duration);

    return Semantics(
      label: semanticLabel ?? 'Icon',
      selected: isSelected,
      button: true,
      child: AnimatedSwitcher(
        duration: effectiveDuration,
        switchInCurve: curve,
        switchOutCurve: curve,
        transitionBuilder: (Widget child, Animation<double> animation) {
          return ScaleTransition(scale: animation, child: child);
        },
        child: Icon(
          icon,
          key: ValueKey<bool>(isSelected), // Triggers the AnimatedSwitcher
          color: color,
          size: size,
        ),
      ),
    );
  }
}
