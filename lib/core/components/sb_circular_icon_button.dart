import 'package:flutter/material.dart';

/// A circular icon button: [icon] centered in a [size]-diameter circle with
/// an optional soft shadow ([hasShadow]), invoking [onPressed] on tap.
///
/// Colors default to the theme's surface and on-surface; [enabled] false
/// dims the button to 40% and ignores taps. [tooltip] (defaulting to
/// [semanticLabel]) shows on hover/long-press, and [semanticLabel] names the
/// otherwise-silent button for screen readers. A non-finite [size] renders
/// as an empty circle.
class SbCircularIconButton extends StatelessWidget {
  /// The icon painted in the center, sized to half the diameter.
  final IconData icon;

  /// Invoked when the button is tapped.
  final VoidCallback onPressed;

  /// Circle fill color; defaults to the theme's surface.
  final Color? backgroundColor;

  /// Icon color; defaults to the theme's on-surface.
  final Color? iconColor;

  /// Diameter of the circle; defaults to 48.
  final double size;

  /// Whether to draw the soft drop shadow; defaults to true.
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
