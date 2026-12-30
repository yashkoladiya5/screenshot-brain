import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A credit-card visual at the standard 1.586 aspect ratio: a gradient
/// ([colorStart] to [colorEnd], default primary to tertiary) with decorative
/// circles, an EMV chip, an optional [logo], the formatted [cardNumber],
/// [cardHolder] and [expiryDate].
///
/// [cardNumber] is stripped to digits, capped at 16, grouped in fours, and —
/// with [isMasked] (default) — shown as bullets except the last four; an
/// empty number renders as four bullet groups. The card is announced to
/// screen readers as "Card ending NNNN, holder, expires date".
class SbCreditCard extends StatelessWidget {
  /// The card number; non-digits are stripped and the result capped at 16
  /// digits.
  final String cardNumber;

  /// Cardholder name printed on the card.
  final String cardHolder;

  /// Expiry date printed on the card.
  final String expiryDate;

  /// Gradient start color; defaults to the theme's primary.
  final Color? colorStart;

  /// Gradient end color; defaults to the theme's tertiary.
  final Color? colorEnd;

  /// Whether to mask all but the last four digits; defaults to true.
  final bool isMasked;

  /// Optional logo drawn in the top-right corner.
  final Widget? logo;

  const SbCreditCard({
    super.key,
    required this.cardNumber,
    required this.cardHolder,
    required this.expiryDate,
    this.colorStart,
    this.colorEnd,
    this.isMasked = true,
    this.logo,
  });

  String _formatCardNumber(String number, bool mask) {
    // Remove all non-digits and cap at the ISO maximum, otherwise a pasted
    // long string overflowed the card's fixed aspect ratio.
    final clean = number.replaceAll(RegExp(r'\D'), '');
    final capped = clean.length > 16 ? clean.substring(0, 16) : clean;
    if (clean.isEmpty) return '•••• •••• •••• ••••';

    String formatted = '';
    for (int i = 0; i < capped.length; i++) {
      if (i > 0 && i % 4 == 0) formatted += ' ';

      // Mask all but last 4
      if (mask && i < capped.length - 4) {
        formatted += '•';
      } else {
        formatted += capped[i];
      }
    }
    return formatted;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final start = colorStart ?? colorScheme.primary;
    final end = colorEnd ?? colorScheme.tertiary;
    final digits = cardNumber.replaceAll(RegExp(r'\D'), '');
    final last4 = digits.length >= 4
        ? digits.substring(digits.length - 4)
        : digits.padLeft(4, '*');

    return Semantics(
      label: 'Card ending $last4, $cardHolder, expires $expiryDate',
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio:
            1.586, // Standard credit card aspect ratio (85.6mm / 53.98mm)
        child: Container(
          padding: const EdgeInsets.all(SBSpacing.xl),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(SBRadius.xl),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [start, end],
            ),
            boxShadow: [
              BoxShadow(
                color: start.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Decorative background circles
              Positioned(
                right: -50,
                top: -50,
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
              ),
              Positioned(
                left: -30,
                bottom: -40,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
              ),

              // Content
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Top Row: Chip and Logo
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // EMV Chip
                      Container(
                        width: 45,
                        height: 32,
                        decoration: BoxDecoration(
                          color: Colors.amber.shade200.withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(SBRadius.sm),
                          border: Border.all(
                            color: Colors.amber.shade400,
                            width: 1,
                          ),
                        ),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: CustomPaint(painter: _ChipPainter()),
                            ),
                          ],
                        ),
                      ),

                      ?logo,
                    ],
                  ),

                  // Card Number
                  Text(
                    _formatCardNumber(cardNumber, isMasked),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      letterSpacing: 2,
                      fontWeight: FontWeight.bold,
                      fontFamily:
                          'monospace', // Gives that fixed-width card number look
                      shadows: [
                        Shadow(
                          color: Colors.black26,
                          offset: Offset(0, 2),
                          blurRadius: 2,
                        ),
                      ],
                    ),
                  ),

                  // Bottom Row: Holder and Expiry
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'CARD HOLDER',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.6),
                                fontSize: 10,
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              cardHolder.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: SBSpacing.md),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'EXPIRES',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.6),
                                fontSize: 10,
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              expiryDate,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChipPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.amber.shade400
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // Draw chip contact lines
    canvas.drawLine(
      Offset(size.width * 0.3, 0),
      Offset(size.width * 0.3, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(size.width * 0.7, 0),
      Offset(size.width * 0.7, size.height),
      paint,
    );

    // Middle horizontal line
    canvas.drawLine(
      Offset(0, size.height * 0.5),
      Offset(size.width, size.height * 0.5),
      paint,
    );

    // Rounded inner rectangle
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(size.width / 2, size.height / 2),
          width: size.width * 0.4,
          height: size.height * 0.6,
        ),
        const Radius.circular(2),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
