import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../design/tokens.dart';
import '../theme/app_colors.dart';

class SbPriceTag extends StatelessWidget {
  final double price;
  final double? originalPrice;
  final String currencySymbol;
  final bool compact;

  const SbPriceTag({
    super.key,
    required this.price,
    this.originalPrice,
    this.currencySymbol = '\$',
    this.compact = false,
  });

  String _formatCurrency(double amount) {
    final safeAmount = amount.isFinite ? amount : 0.0;
    return NumberFormat.currency(
      // Pin the locale: a generic component must not switch grouping and
      // decimal separators per device.
      locale: 'en_US',
      symbol: currencySymbol,
      decimalDigits: safeAmount.truncateToDouble() == safeAmount ? 0 : 2,
    ).format(safeAmount);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final safePrice = price.isFinite ? price : 0.0;
    final safeOriginal = originalPrice != null && originalPrice!.isFinite
        ? originalPrice
        : null;
    final hasDiscount = safeOriginal != null && safeOriginal > safePrice;
    final priceStr = _formatCurrency(safePrice);
    final discountColor = AppColors.successFor(theme.brightness);
    final originalStr = hasDiscount ? _formatCurrency(safeOriginal) : null;

    return Semantics(
      label: originalStr == null
          ? 'Price $priceStr'
          : 'Price $priceStr, originally $originalStr',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            priceStr,
            style:
                (compact
                        ? theme.textTheme.titleMedium
                        : theme.textTheme.headlineSmall)
                    ?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: hasDiscount
                          ? discountColor
                          : colorScheme.onSurface,
                    ),
          ),
          if (hasDiscount) ...[
            SizedBox(width: compact ? SBSpacing.xs : SBSpacing.sm),
            Text(
              originalStr!,
              style:
                  (compact
                          ? theme.textTheme.bodyMedium
                          : theme.textTheme.titleMedium)
                      ?.copyWith(
                        color: colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.7,
                        ),
                        decoration: TextDecoration.lineThrough,
                        decorationColor: colorScheme.onSurfaceVariant
                            .withValues(alpha: 0.7),
                      ),
            ),
          ],
        ],
      ),
    );
  }
}
