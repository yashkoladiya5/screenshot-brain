import 'package:flutter/material.dart';
import '../theme/theme_extensions.dart';

enum SbStatusDotState { online, offline, away, busy }

class SbStatusDot extends StatelessWidget {
  final SbStatusDotState state;
  final double size;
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
        return context.sb.success;
      case SbStatusDotState.offline:
        return colorScheme.outlineVariant;
      case SbStatusDotState.away:
        return context.sb.warning;
      case SbStatusDotState.busy:
        return colorScheme.error;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final color = _getColor(context, colorScheme);
    final dotSize = size < 0 ? 0.0 : size;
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
