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
    return Semantics(
      label: semanticLabel ?? (isSelected ? 'Selected' : 'Not selected'),
      child: AnimatedSwitcher(
        duration: duration,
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
