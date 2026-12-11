import 'package:flutter/material.dart';
import '../design/tokens.dart';

class SbIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final Color? color;
  final Color? backgroundColor;
  final double size;
  final EdgeInsetsGeometry? padding;

  /// Tooltip and accessibility label. When null the button falls back to a
  /// generic label so it is never announced as an unlabelled button.
  final String? tooltip;

  /// Disables the button, dimming it and ignoring taps.
  final bool enabled;

  /// Optional screen-reader label when the tooltip is too visual.
  final String? semanticLabel;

  const SbIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.color,
    this.backgroundColor,
    this.size = SBSizes.iconMd,
    this.padding,
    this.tooltip,
    this.enabled = true,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final iconColor = color ?? colorScheme.primary;
    final bg = backgroundColor ?? colorScheme.primary.withValues(alpha: 0.1);
    final label = semanticLabel ?? tooltip ?? 'Button';
    final iconSize = size.isFinite && size > 0 ? size : 0.0;

    final button = Semantics(
      button: true,
      enabled: enabled,
      label: label,
      // Excluding the InkWell also removes its tap action, so the semantics
      // node needs its own.
      onTap: enabled ? onPressed : null,
      excludeSemantics: true,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(SBRadius.md),
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(SBRadius.md),
          child: Opacity(
            opacity: enabled ? 1 : 0.4,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: SBSizes.minTouchTarget,
                minHeight: SBSizes.minTouchTarget,
              ),
              child: Padding(
                padding: padding ?? const EdgeInsets.all(SBSpacing.sm),
                child: Icon(icon, size: iconSize, color: iconColor),
              ),
            ),
          ),
        ),
      ),
    );

    final message = tooltip;
    if (message == null || message.isEmpty) return button;
    return Tooltip(message: message, child: button);
  }
}
