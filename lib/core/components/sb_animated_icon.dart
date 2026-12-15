import 'package:flutter/material.dart';

class SbAnimatedIcon extends StatelessWidget {
  final IconData icon;
  final bool isSelected;
  final Color? color;
  final double? size;
  final Duration duration;
  final Curve curve;

  /// Accessibility label; defaults to the selected state wording.
  final String? semanticLabel;

  const SbAnimatedIcon({
    super.key,
    required this.icon,
    required this.isSelected,
    this.color,
    this.size,
    this.duration = const Duration(milliseconds: 300),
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
