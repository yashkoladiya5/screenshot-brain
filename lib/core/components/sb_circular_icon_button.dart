import 'package:flutter/material.dart';

class SbCircularIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final Color? backgroundColor;
  final Color? iconColor;
  final double size;
  final bool hasShadow;

  /// Screen-reader label for the icon-only button. Icons carry no text, so
  /// without it assistive tech would announce only "button".
  final String? semanticLabel;

  /// Optional hover/long-press tooltip; defaults to [semanticLabel].
  final String? tooltip;

  /// Disables the button, dimming it and ignoring taps.
  final bool enabled;

  const SbCircularIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.backgroundColor,
    this.iconColor,
    this.size = 48.0,
    this.hasShadow = true,
    this.semanticLabel,
    this.tooltip,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final bg = backgroundColor ?? colorScheme.surface;
    final fg = iconColor ?? colorScheme.onSurface;
    final label = semanticLabel ?? tooltip;
    // A NaN/negative diameter asserts inside Container and makes the icon
    // size NaN; clamp to an empty circle instead.
    final diameter = size.isFinite && size > 0 ? size : 0.0;

    final button = Semantics(
      button: true,
      enabled: enabled,
      label: label,
      onTap: enabled ? onPressed : null,
      excludeSemantics: true,
      child: Opacity(
        opacity: enabled ? 1 : 0.4,
        child: Container(
          width: diameter,
          height: diameter,
          decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            boxShadow: hasShadow && enabled
                ? [
                    BoxShadow(
                      color: colorScheme.shadow.withValues(alpha: 0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: enabled ? onPressed : null,
              customBorder: const CircleBorder(),
              child: Icon(icon, color: fg, size: diameter * 0.5),
            ),
          ),
        ),
      ),
    );

    final message = tooltip ?? semanticLabel;
    if (message == null || message.isEmpty) return button;
    return Tooltip(message: message, child: button);
  }
}
