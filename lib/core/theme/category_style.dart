import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Colour + icon for one category label.
///
/// Kept in one place because the same switch was copy-pasted into the library,
/// detail, search, category and expense screens; each copy could silently
/// drift when the palette changed.
@immutable
/// Colour and icon for one category bucket.
///
/// `containerColor`/`onContainerColor` resolve a legible badge pair for both
/// themes, and `withColor` derives a recoloured copy without losing the icon.
class CategoryStyle {
  final Color color;
  final IconData icon;

  const CategoryStyle(this.color, this.icon);

  /// Soft badge background for [color] that stays legible in both themes.
  Color containerColor() => color.withValues(alpha: 0.16);

  /// Readable foreground for text/icons placed on [containerColor]. The raw
  /// category hue is usually too light for small text, so it is darkened
  /// slightly toward its own shade instead of being used directly.
  Color onContainerColor(Brightness brightness) => brightness == Brightness.dark
      ? color
      : Color.lerp(color, Colors.black, 0.25)!;

  /// A copy with the icon and colour swapped, for callers that need the same
  /// concept in a different hue (e.g. a muted "Other" bucket).
  CategoryStyle withColor(Color replaced) => CategoryStyle(replaced, icon);
}

/// Screenshot taxonomy from `CategorizationService`.
const Map<String, CategoryStyle> kScreenshotCategoryStyles = {
  'Payments': CategoryStyle(AppColors.categoryPayments, Icons.payments_rounded),
  'UPI Receipts': CategoryStyle(
    AppColors.categoryUpi,
    Icons.account_balance_rounded,
  ),
  'Shopping': CategoryStyle(
    AppColors.categoryShopping,
    Icons.shopping_bag_rounded,
  ),
  'Travel Tickets': CategoryStyle(
    AppColors.categoryTravel,
    Icons.flight_rounded,
  ),
  'Bills': CategoryStyle(AppColors.categoryBills, Icons.receipt_long_rounded),
  'Documents': CategoryStyle(
    AppColors.categoryDocuments,
    Icons.description_rounded,
  ),
  'OTP Screenshots': CategoryStyle(AppColors.categoryOtp, Icons.sms_rounded),
  'Addresses': CategoryStyle(
    AppColors.categoryAddress,
    Icons.location_on_rounded,
  ),
  'Notes': CategoryStyle(AppColors.categoryNotes, Icons.note_rounded),
  'Social Media': CategoryStyle(AppColors.categorySocial, Icons.person_rounded),
  'Other': CategoryStyle(AppColors.categoryOther, Icons.folder_rounded),
};

/// Expense sub-taxonomy from `ExpenseExtractionService`.
///
/// This is deliberately separate from the screenshot list: an expense
/// "Shopping" row and a screenshot "Shopping" row are different buckets even
/// when they share a colour.
const Map<String, CategoryStyle> kExpenseCategoryStyles = {
  'Food': CategoryStyle(AppColors.categoryPayments, Icons.restaurant_rounded),
  'Travel': CategoryStyle(AppColors.categoryTravel, Icons.flight_rounded),
  'Shopping': CategoryStyle(
    AppColors.categoryShopping,
    Icons.shopping_bag_rounded,
  ),
  'Bills': CategoryStyle(AppColors.categoryBills, Icons.receipt_long_rounded),
  'Healthcare': CategoryStyle(
    AppColors.categoryAddress,
    Icons.medical_services_rounded,
  ),
  'Entertainment': CategoryStyle(AppColors.categorySocial, Icons.movie_rounded),
  'Other': CategoryStyle(AppColors.categoryOther, Icons.receipt_rounded),
};

const CategoryStyle _fallback = CategoryStyle(
  AppColors.categoryOther,
  Icons.folder_rounded,
);

CategoryStyle _styleFor(Map<String, CategoryStyle> styles, String? category) {
  final key = category?.trim();
  if (key == null || key.isEmpty) return _fallback;
  final exact = styles[key];
  if (exact != null) return exact;
  final lower = key.toLowerCase();
  for (final entry in styles.entries) {
    if (entry.key.toLowerCase() == lower) return entry.value;
  }
  return _fallback;
}

/// Style for a stored screenshot category. Padded/blank labels fall back to
/// the `Other` style, matching `effectiveCategoryOf` bucketing. Lookup is
/// case-insensitive so legacy `bills` rows still get the Bills style.
CategoryStyle screenshotCategoryStyle(String? category) =>
    _styleFor(kScreenshotCategoryStyles, category);

/// Every screenshot category label in display order.
List<String> get screenshotCategoryLabels =>
    kScreenshotCategoryStyles.keys.toList(growable: false);

/// Every expense category label in display order.
List<String> get expenseCategoryLabels =>
    kExpenseCategoryStyles.keys.toList(growable: false);

/// Style for an expense category label (trimmed, case-insensitive).
CategoryStyle expenseCategoryStyle(String? category) =>
    _styleFor(kExpenseCategoryStyles, category);
