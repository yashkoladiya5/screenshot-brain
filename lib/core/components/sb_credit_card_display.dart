import 'package:flutter/material.dart';
import '../design/tokens.dart';

/// A visual credit-card mock: a gradient card with an EMV chip, a
/// (optionally masked) card number, the holder name and the expiry date.
///
/// The card is announced to screen readers as "Card ending NNNN, holder,
/// expires ..." so the raw number never reaches the semantics tree. When
/// [isMasked] is true and at least four digits are present the number
/// renders as `**** **** **** NNNN`; otherwise visible digits are grouped
/// in blocks of four with the remaining blocks padded with bullets.
class SbCreditCardDisplay extends StatelessWidget {
  /// The card number; non-digit characters are ignored.
  final String cardNumber;

  /// The name printed on the card, rendered uppercased.
  final String cardHolderName;

  /// The expiry string, e.g. `12/28`, shown verbatim.
  final String expiryDate;

  /// Whether to hide all but the last four digits; defaults to true.
  final bool isMasked;

  /// The gradient's top-left color; defaults to `colorScheme.primary`.
  final Color? startColor;

  /// The gradient's bottom-right color; defaults to `colorScheme.tertiary`.
  final Color? endColor;

  /// Optional top-right logo widget; defaults to a credit-card glyph.
  final Widget? customLogo;

  /// Height of the card; defaults to a standard 220 logical pixels.
  final double height;

  const SbCreditCardDisplay({
    super.key,
    required this.cardNumber,
    required this.cardHolderName,
    required this.expiryDate,
    this.isMasked = true,
    this.startColor,
    this.endColor,
    this.customLogo,
    this.height = 220,
  });

  String get _displayCardNumber {
    if (cardNumber.isEmpty) return '**** **** **** ****';

    // Remove all non-digits
    final digitsOnly = cardNumber.replaceAll(RegExp(r'\D'), '');

    // Mask logic
    if (isMasked && digitsOnly.length >= 4) {
      final last4 = digitsOnly.substring(digitsOnly.length - 4);
      return '**** **** **** $last4';
    }

    // Group the visible digits into blocks of four and pad the remaining
    // block(s) with bullets. The previous `padRight(...).replaceAll('*',
    // '* ')` produced malformed spacing for short or 4-digit numbers.
    final visible = digitsOnly.substring(0, digitsOnly.length.clamp(0, 16));
    final groups = <String>[];
    for (var i = 0; i < visible.length; i += 4) {
      groups.add(visible.substring(i, (i + 4).clamp(0, visible.length)));
    }
    while (groups.length < 4) {
      groups.add('••••');
    }
    return groups.join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final gradientStart = startColor ?? colorScheme.primary;
    final gradientEnd = endColor ?? colorScheme.tertiary;
    final height = this.height.isFinite && this.height > 0 ? this.height : 0.0;

    final digits = cardNumber.replaceAll(RegExp(r'\D'), '');
    final last4 = digits.length >= 4
        ? digits.substring(digits.length - 4)
        : digits.padLeft(4, '*');
    return Semantics(
      label: 'Card ending $last4, $cardHolderName, expires $expiryDate',
      excludeSemantics: true,
      child: Container(
        width: double.infinity,
        height: height,
        padding: const EdgeInsets.all(SBSpacing.xl),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(SBRadius.xl),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [gradientStart, gradientEnd],
          ),
          boxShadow: [
            BoxShadow(
              color: gradientStart.withValues(alpha: 0.3),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Background Decor elements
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
              bottom: -30,
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.1),
                ),
              ),
            ),

            // Card Content
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // EMV Chip mock
                    Container(
                      width: 45,
                      height: 35,
                      decoration: BoxDecoration(
                        color: Colors.amber.shade200,
                        borderRadius: BorderRadius.circular(SBRadius.sm),
                        gradient: LinearGradient(
                          colors: [
                            Colors.amber.shade200,
                            Colors.amber.shade400,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Stack(
                        children: [
                          Center(
                            child: Container(
                              width: 25,
                              height: 15,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: Colors.black12,
                                  width: 1,
                                ),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (customLogo != null)
                      customLogo!
                    else
                      const Icon(
                        Icons.credit_card_rounded,
                        color: Colors.white70,
                        size: 32,
                      ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _displayCardNumber,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontFamily: 'monospace',
                        letterSpacing: 2.0,
                        fontWeight: FontWeight.w600,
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
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: Colors.white54,
                                  letterSpacing: 1.0,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                cardHolderName.toUpperCase(),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.5,
                                ),
                                textScaler: MediaQuery.textScalerOf(
                                  context,
                                ).clamp(maxScaleFactor: 1.2),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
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
                                'VALID THRU',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: Colors.white54,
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
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.5,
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
          ],
        ),
      ),
    );
  }
}
