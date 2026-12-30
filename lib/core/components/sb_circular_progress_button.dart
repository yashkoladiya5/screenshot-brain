import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A floating action button that doubles as a loading state: while
/// [isLoading] the [icon] is replaced by a spinner, the button's diameter
/// shrinks by 12 px and its elevation drops to zero, and a faint ring pulses
/// behind it (the shrink animates over 200 ms, instantly under reduced
/// motion).
///
/// Taps and the screen-reader tap action are ignored while loading, and the
/// announcement switches to "Loading". Colors default to the theme's primary
/// and on-primary; [semanticLabel] names the otherwise icon-only button.
class SbCircularProgressButton extends StatelessWidget {
  /// Invoked when the button is tapped; ignored while [isLoading].
  final VoidCallback? onPressed;

  /// Whether the button shows its loading state; defaults to false.
  final bool isLoading;

  /// Icon shown when not loading; defaults to a forward arrow.
  final IconData icon;

  /// Diameter of the button; defaults to 56.
  final double size;

  /// Button fill color; defaults to the theme's primary.
  final Color? color;

  /// Icon and spinner color; defaults to on-primary.
  final Color? iconColor;

  /// Screen-reader label for the icon-only button.
  final String? semanticLabel;

  const SbCircularProgressButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
    this.icon = Icons.arrow_forward_rounded,
    this.size = 56.0,
    this.color,
    this.iconColor,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final buttonColor = color ?? colorScheme.primary;
    final fgColor = iconColor ?? colorScheme.onPrimary;
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Semantics(
      button: true,
      enabled: !isLoading && onPressed != null,
      label: isLoading ? 'Loading' : (semanticLabel ?? 'Button'),
      onTap: isLoading ? null : onPressed,
      excludeSemantics: true,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (isLoading)
              SizedBox(
                width: size,
                height: size,
                child: CircularProgressIndicator(
                  strokeWidth: 3.0,
                  color: buttonColor,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    buttonColor.withValues(alpha: 0.5),
                  ),
                ),
              ),
            AnimatedContainer(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              width: isLoading ? size - 12 : size,
              height: isLoading ? size - 12 : size,
              child: FloatingActionButton(
                heroTag: null,
                onPressed: isLoading ? null : onPressed,
                elevation: isLoading ? 0 : 4,
                backgroundColor: buttonColor,
                foregroundColor: fgColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(SBRadius.full),
                ),
                child: isLoading
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: fgColor,
                        ),
                      )
                    : Icon(icon),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
