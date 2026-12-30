import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A full-width credit-card visual: a [color]-based gradient (fading through
/// lighter shades) with a [customLogo] (default a card icon), a contactless
/// glyph, the formatted [cardNumber], [cardHolder] and [expiryDate].
///
/// With [isObscured] (default) the number is shown as "•••• •••• •••• NNNN"
/// for any length — including 15-digit Amex numbers — so the full PAN is
/// never exposed; unobscured, digits are grouped in fours (capped at 16) and
/// padded with bullet groups. The card is announced to screen readers as
/// "Card ending NNNN, holder, expires date".
class SbCreditCardWidget extends StatelessWidget {
  /// The card number; non-digits are stripped before formatting.
  final String cardNumber;

  /// Cardholder name printed on the card.
  final String cardHolder;

  /// Expiry date printed on the card.
  final String expiryDate;

  /// Base color of the gradient; defaults to the theme's primary.
  final Color? color;

  /// Optional logo in the top-left corner; defaults to a card icon.
  final Widget? customLogo;

  /// Whether to hide all but the last four digits; defaults to true.
  final bool isObscured;

  const SbCreditCardWidget({
    super.key,
    required this.cardNumber,
    required this.cardHolder,
    required this.expiryDate,
    this.color,
    this.customLogo,
    this.isObscured = true,
  });

  String _formatCardNumber(String number, bool obscure) {
    final cleaned = number.replaceAll(RegExp(r'\D'), '');
    if (cleaned.isEmpty) return '•••• •••• •••• ••••';

    // Mask anything distinguishable, including 15-digit Amex numbers: the old
    // `< 16` branch returned the raw number, exposing a full PAN despite
    // `isObscured` being true.
    if (obscure) {
      final last4 = cleaned.length <= 4
          ? cleaned
          : cleaned.substring(cleaned.length - 4);
      return '•••• •••• •••• $last4';
    }

    final groups = <String>[];
    for (var i = 0; i < cleaned.length && i < 16; i += 4) {
      groups.add(cleaned.substring(i, (i + 4).clamp(0, cleaned.length)));
    }
    while (groups.length < 4) {
      groups.add('••••');
    }
    return groups.join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cardColor = color ?? theme.colorScheme.primary;
    final digits = cardNumber.replaceAll(RegExp(r'\D'), '');
    final last4 = digits.length >= 4
        ? digits.substring(digits.length - 4)
        : digits.padLeft(4, '*');

    return Semantics(
      label: 'Card ending $last4, $cardHolder, expires $expiryDate',
      excludeSemantics: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(SBSpacing.xl),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(SBRadius.xl),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              cardColor,
              cardColor.withValues(alpha: 0.8),
              cardColor.withValues(alpha: 0.6),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: cardColor.withValues(alpha: 0.3),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                customLogo ??
                    Icon(
                      Icons.credit_card_rounded,
                      color: Colors.white.withValues(alpha: 0.8),
                      size: 32,
                    ),
                Icon(
                  Icons.contactless_rounded,
                  color: Colors.white.withValues(alpha: 0.8),
                  size: 28,
                ),
              ],
            ),
            const SizedBox(height: SBSpacing.xxl),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                _formatCardNumber(cardNumber, isObscured),
                maxLines: 1,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  letterSpacing: 2.5,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'monospace',
                ),
              ),
            ),
            const SizedBox(height: SBSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CARD HOLDER',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.6),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        cardHolder.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textScaler: MediaQuery.textScalerOf(
                          context,
                        ).clamp(maxScaleFactor: 1.2),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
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
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        expiryDate,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textScaler: MediaQuery.textScalerOf(
                          context,
                        ).clamp(maxScaleFactor: 1.2),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
