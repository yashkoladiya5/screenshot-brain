import 'package:flutter/material.dart';

/// A ticket-shaped layout: [topContent] and [bottomContent] in a
/// [backgroundColor] column joined by a perforated divider — half-circle
/// punch holes at both edges (showing the scaffold background) and a dashed
/// rule between them — with concave arcs cut out of the facing corners of
/// each section.
///
/// [punchRadius] sets the hole/arc radius (non-finite or non-positive values
/// render as 0), [dashWidth] the dash length (falls back to 6) and
/// [dashSpace] the gap (falls back to 4; negative gaps are treated as 4).
/// [backgroundColor] defaults to the theme's surface container and the dash
/// is a half-alpha outline variant. There is no semantics wrapper — the
/// content widgets provide their own.
class SbTicketView extends StatelessWidget {
  /// The upper section above the perforation.
  final Widget topContent;

  /// The lower section below the perforation.
  final Widget bottomContent;

  /// Fill color of both sections and the divider; defaults to the theme's
  /// surface container.
  final Color? backgroundColor;

  /// Radius of the punch holes and the concave corner cutouts; defaults to
  /// 12.
  final double punchRadius;

  /// Length of each dash in the perforation; defaults to 6.
  final double dashWidth;

  /// Gap between dashes; defaults to 4.
  final double dashSpace;

  const SbTicketView({
    super.key,
    required this.topContent,
    required this.bottomContent,
    this.backgroundColor,
    this.punchRadius = 12.0,
    this.dashWidth = 6.0,
    this.dashSpace = 4.0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bgColor =
        backgroundColor ?? theme.colorScheme.surfaceContainerHighest;
    final radius = punchRadius.isFinite && punchRadius > 0 ? punchRadius : 0.0;
    final dash = dashWidth.isFinite && dashWidth > 0 ? dashWidth : 6.0;
    final gap = dashSpace.isFinite && dashSpace >= 0 ? dashSpace : 4.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Top Section
        ClipPath(
          clipper: _TicketTopClipper(punchRadius: radius),
          child: Container(
            width: double.infinity,
            color: bgColor,
            child: topContent,
          ),
        ),

        // Divider Section
        Container(
          height: radius * 2,
          color: bgColor,
          child: Stack(
            children: [
              // Left Punch Hole (Half circle)
              Positioned(
                left: -radius,
                top: 0,
                bottom: 0,
                child: Container(
                  width: radius * 2,
                  decoration: BoxDecoration(
                    color: theme.scaffoldBackgroundColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ),

              // Right Punch Hole (Half circle)
              Positioned(
                right: -radius,
                top: 0,
                bottom: 0,
                child: Container(
                  width: radius * 2,
                  decoration: BoxDecoration(
                    color: theme.scaffoldBackgroundColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ),

              // Dashed Line
              Positioned.fill(
                left: punchRadius,
                right: punchRadius,
                child: CustomPaint(
                  painter: _DashedLinePainter(
                    color: theme.colorScheme.outlineVariant.withValues(
                      alpha: 0.5,
                    ),
                    dashWidth: dash,
                    dashSpace: gap,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Bottom Section
        ClipPath(
          clipper: _TicketBottomClipper(punchRadius: radius),
          child: Container(
            width: double.infinity,
            color: bgColor,
            child: bottomContent,
          ),
        ),
      ],
    );
  }
}

class _TicketTopClipper extends CustomClipper<Path> {
  final double punchRadius;

  _TicketTopClipper({required this.punchRadius});

  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height);
    // Draw inverted arc on bottom left
    path.arcToPoint(
      Offset(punchRadius, size.height - punchRadius),
      radius: Radius.circular(punchRadius),
      clockwise: true,
    );
    path.lineTo(size.width - punchRadius, size.height - punchRadius);
    // Draw inverted arc on bottom right
    path.arcToPoint(
      Offset(size.width, size.height),
      radius: Radius.circular(punchRadius),
      clockwise: true,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _TicketTopClipper oldClipper) {
    return oldClipper.punchRadius != punchRadius;
  }
}

class _TicketBottomClipper extends CustomClipper<Path> {
  final double punchRadius;

  _TicketBottomClipper({required this.punchRadius});

  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(0, 0);
    // Draw inverted arc on top left
    path.arcToPoint(
      Offset(punchRadius, punchRadius),
      radius: Radius.circular(punchRadius),
      clockwise: false,
    );
    path.lineTo(size.width - punchRadius, punchRadius);
    // Draw inverted arc on top right
    path.arcToPoint(
      Offset(size.width, 0),
      radius: Radius.circular(punchRadius),
      clockwise: false,
    );
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _TicketBottomClipper oldClipper) {
    return oldClipper.punchRadius != punchRadius;
  }
}

class _DashedLinePainter extends CustomPainter {
  final Color color;
  final double dashWidth;
  final double dashSpace;

  _DashedLinePainter({
    required this.color,
    required this.dashWidth,
    required this.dashSpace,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // A zero dash width made the loop below never advance and hang the app.
    if (dashWidth <= 0 || dashWidth + dashSpace <= 0) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    double startX = 0;
    final y = size.height / 2;

    while (startX < size.width) {
      canvas.drawLine(Offset(startX, y), Offset(startX + dashWidth, y), paint);
      startX += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.dashWidth != dashWidth ||
        oldDelegate.dashSpace != dashSpace;
  }
}
