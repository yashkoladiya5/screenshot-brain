import 'package:flutter/material.dart';

/// A corner ribbon overlay: [text] (uppercased, bold, letterspaced) on a
/// diagonal 45-degree [color] band across the top-right corner of [child],
/// clipped to the widget bounds so the ribbon ends cleanly.
///
/// [textColor] defaults to white and the ribbon spans 40 px of horizontal
/// padding past the corner. The ribbon is announced to screen readers with
/// [semanticLabel] (default the visible text) in addition to the child's own
/// content.
class SbRibbonBanner extends StatelessWidget {
  /// The content the ribbon is draped over.
  final Widget child;

  /// Ribbon label, rendered uppercased.
  final String text;

  /// Fill color of the ribbon band; defaults to red.
  final Color color;

  /// Color of the ribbon text; defaults to white.
  final Color textColor;

  /// Accessibility label; defaults to the ribbon text.
  final String? semanticLabel;

  const SbRibbonBanner({
    super.key,
    required this.child,
    required this.text,
    this.color = Colors.red,
    this.textColor = Colors.white,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel ?? text,
      child: ClipRect(
        child: Stack(
          children: [
            child,
            Positioned(
              top: 20,
              right: -30,
              child: Transform.rotate(
                angle: 0.785398, // 45 degrees in radians
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 40,
                    vertical: 4,
                  ),
                  color: color,
                  child: Text(
                    text.toUpperCase(),
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                      letterSpacing: 1.0,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
