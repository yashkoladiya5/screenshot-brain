import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class SbPriceText extends StatelessWidget {
  final double amount;
  final String currencyCode;
  final bool isDiscounted;
  final TextStyle? style;

  /// Optional symbol override; when omitted the code is mapped to a symbol
  /// (`INR` -> `₹`, `EUR` -> `€`) instead of always showing `$`.
  final String? symbol;

  const SbPriceText({
    super.key,
    required this.amount,
    this.currencyCode = 'USD',
    this.isDiscounted = false,
    this.style,
    this.symbol,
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

    final formattedPrice = NumberFormat.currency(
      symbol: _symbolFor(currencyCode),
      decimalDigits: 2,
    ).format(amount);

    final defaultStyle = theme.textTheme.titleMedium?.copyWith(
      color: isDiscounted
          ? colorScheme.onSurfaceVariant
          : colorScheme.onSurface,
      fontWeight: isDiscounted ? FontWeight.normal : FontWeight.w600,
      decoration: isDiscounted
          ? TextDecoration.lineThrough
          : TextDecoration.none,
    );

    return Text(
      formattedPrice,
      style: style?.merge(defaultStyle) ?? defaultStyle,
    );
  }
}
