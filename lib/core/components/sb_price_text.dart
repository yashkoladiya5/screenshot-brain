import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// A formatted price: [amount] rendered with [NumberFormat.currency] for
/// [currencyCode] (default USD), with the symbol mapped per currency (INR ->
/// ₹, EUR -> €, GBP -> £, JPY -> ¥; anything else $) unless overridden by
/// [symbol].
///
/// JPY gets zero decimal digits (it has no minor unit) and every other
/// currency two. [locale] (default en_IN) pins the grouping so the same
/// price renders identically on every device. With [isDiscounted] the price
/// is drawn struck-through in the muted variant color; [style] merges over
/// the default. Screen readers hear [semanticLabel] or the formatted price.
class SbPriceText extends StatelessWidget {
  /// The numeric amount to format.
  final double amount;

  /// ISO currency code driving the default symbol and decimals; defaults to
  /// USD.
  final String currencyCode;

  /// Draws the price struck-through and muted, for crossed-out old prices.
  final bool isDiscounted;

  /// Extra style merged over the default title-medium styling.
  final TextStyle? style;

  /// Optional symbol override; when omitted the code is mapped to a symbol
  /// (`INR` -> `₹`, `EUR` -> `€`) instead of always showing `$`.
  final String? symbol;

  /// Locale used for grouping/decimal separators. Pinned by default so the
  /// same price renders identically on every device (the device locale made
  /// INR read `₹1,29,900` on one phone and `₹129.900,00` on another).
  final String locale;

  /// Optional accessibility label; defaults to the formatted price.
  final String? semanticLabel;

  const SbPriceText({
    super.key,
    required this.amount,
    this.currencyCode = 'USD',
    this.isDiscounted = false,
    this.style,
    this.symbol,
    this.locale = 'en_IN',
    this.semanticLabel,
  });

  String _symbolFor(String code) =>
      symbol ??
      switch (code.toUpperCase()) {
        'INR' => '₹',
        'EUR' => '€',
        'GBP' => '£',
        'JPY' => '¥',
        _ => r'$',
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final code = currencyCode.trim().toUpperCase();
    final formattedPrice = NumberFormat.currency(
      locale: locale,
      symbol: _symbolFor(code),
      // Yen has no minor unit; forcing two decimals rendered ¥1,200.00.
      decimalDigits: code == 'JPY' ? 0 : 2,
    ).format(amount.isFinite ? amount : 0);

    final defaultStyle = theme.textTheme.titleMedium?.copyWith(
      color: isDiscounted
          ? colorScheme.onSurfaceVariant
          : colorScheme.onSurface,
      fontWeight: isDiscounted ? FontWeight.normal : FontWeight.w600,
      decoration: isDiscounted
          ? TextDecoration.lineThrough
          : TextDecoration.none,
    );

    return Semantics(
      label: semanticLabel ?? formattedPrice,
      excludeSemantics: true,
      child: Text(
        formattedPrice,
        style: style?.merge(defaultStyle) ?? defaultStyle,
      ),
    );
  }
}
