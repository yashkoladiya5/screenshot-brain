import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Dark mode (primary)
  static const background = Color(0xFF0F172A);
  static const surface = Color(0xFF111827);
  static const card = Color(0xFF1E293B);
  static const elevated = Color(0xFF273449);
  static const border = Color(0xFF334155);
  static const borderLight = Color(0xFF1E293B);

  static const primary = Color(0xFF00E5FF);
  static const primaryDim = Color(0xFF0097A7);
  static const onPrimary = Color(0xFF0F172A);
  static const primaryContainer = Color(0xFF003544);
  static const onPrimaryContainer = Color(0xFF97F0FF);

  static const secondary = Color(0xFFC084FC);

  /// Dark ink for text/icons painted on [secondary]. Reusing [textPrimary]
  /// here gave 2.77:1 on the light violet, which is unreadable.
  static const onSecondary = Color(0xFF0F172A);
  static const secondaryDim = Color(0xFF7C3AED);
  static const secondaryContainer = Color(0xFF3B0764);
  static const onSecondaryContainer = Color(0xFFE9D5FF);

  static const success = Color(0xFF10B981);
  static const onSuccess = Color(0xFF0F172A);
  static const successContainer = Color(0xFF064E3B);
  static const warning = Color(0xFFF59E0B);
  static const onWarning = Color(0xFF0F172A);
  static const warningContainer = Color(0xFF451A03);
  static const error = Color(0xFFEF4444);

  /// Dark ink for the bright dark-mode error: white on [error] measures
  /// 4.01:1 and misses AA, while 0F172A on it measures 4.77:1. Light mode
  /// uses [lightOnError] (white on the darker red, 5.12:1).
  static const onError = Color(0xFF0F172A);
  static const errorContainer = Color(0xFF450A0A);

  /// Readable foreground on [errorContainer] (was previously the container
  /// color itself, rendering error text invisible).
  static const onErrorContainer = Color(0xFFFECACA);

  static const tertiary = Color(0xFF38BDF8);
  static const onTertiary = Color(0xFF0F172A);

  /// Container pair for the metered/tertiary warning state (the connectivity
  /// banner paints on these). The theme previously left them unset, so M3
  /// filled them with its own violet family and the banner clashed with the
  /// sky-blue tertiary accent everywhere else.
  static const tertiaryContainer = Color(0xFF082F49);

  /// Readable ink on [tertiaryContainer] (13.4:1).
  static const onTertiaryContainer = Color(0xFFBAE6FD);

  static const textPrimary = Color(0xFFF8FAFC);
  static const textSecondary = Color(0xFF94A3B8);

  /// Tertiary text (input hints, `labelSmall`, unselected tab/nav labels) has
  /// to clear WCAG AA on the lightest surface it sits on, which is [elevated]
  /// (the input fill). The previous 64748B managed only 2.59:1 there.
  static const textTertiary = Color(0xFF8A9BB0);
  static const textInverse = Color(0xFF0F172A);

  static const shimmerBase = Color(0xFF1E293B);
  static const shimmerHighlight = Color(0xFF273449);

  // Light mode
  static const lightBackground = Color(0xFFF8FAFC);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightCard = Color(0xFFFFFFFF);
  static const lightElevated = Color(0xFFF1F5F9);
  static const lightBorder = Color(0xFFE2E8F0);
  static const lightBorderLight = Color(0xFFF1F5F9);

  static const lightTextPrimary = Color(0xFF0F172A);
  static const lightTextSecondary = Color(0xFF475569);

  /// Mirror of the dark note above: 94A3B8 on a white card is only 2.86:1 and
  /// 2.58:1 on the [lightElevated] input fill, so hints and `labelSmall`
  /// captions failed AA in light mode. 64748B is 5.61:1 / 5.06:1 there.
  static const lightTextTertiary = Color(0xFF64748B);

  /// Cyan brand darkened from 0097A7 (3.75:1 against [lightBackground],
  /// 3.95:1 on [lightSurface]): lightPrimary doubles as the ElevatedButton /
  /// TextButton / selected-tab text colour, where AA needs 4.5:1.
  static const lightPrimary = Color(0xFF007E93);
  static const lightPrimaryContainer = Color(0xFFB3F0FF);
  static const lightSecondary = Color(0xFF7C3AED);

  /// White ink for the deep violet light-mode secondary; the theme previously
  /// reused lightTextPrimary here, which is only 3.01:1 on 7C3AED.
  static const lightOnSecondary = Color(0xFFFFFFFF);
  static const lightSecondaryContainer = Color(0xFFEDE9FE);

  static const lightSuccess = Color(0xFF059669);
  static const lightWarning = Color(0xFFD97706);
  static const lightError = Color(0xFFDC2626);

  /// White on the darker light-mode red is 5.12:1, so light mode keeps the
  /// light ink that dark mode had to give up.
  static const lightOnError = Color(0xFFFFFFFF);

  // Light-mode containers and their readable foregrounds.
  static const lightOnPrimaryContainer = Color(0xFF003544);
  static const lightOnSecondaryContainer = Color(0xFF3B0764);
  static const lightSuccessContainer = Color(0xFFD1FAE5);
  static const lightWarningContainer = Color(0xFFFEF3C7);
  static const lightErrorContainer = Color(0xFFFEE2E2);
  static const lightOnErrorContainer = Color(0xFF7F1D1D);

  /// 0284C7 left lightOnTertiary at 4.42:1; 0274AE is 5.61:1.
  static const lightTertiary = Color(0xFF0274AE);
  static const lightOnTertiary = Color(0xFFF8FAFC);

  /// Light-mode counterpart of the dark [tertiaryContainer] pair; the pale
  /// sky fill keeps the metered banner in the same family as the accent.
  static const lightTertiaryContainer = Color(0xFFE0F2FE);
  static const lightOnTertiaryContainer = Color(0xFF0C4A6E);
  static const lightPrimaryDim = Color(0xFF00BCD4);
  static const lightSecondaryDim = Color(0xFF7C3AED);
  static const lightShimmerBase = Color(0xFFE2E8F0);
  static const lightShimmerHighlight = Color(0xFFF1F5F9);

  // Category colors (shared across themes)
  static const categoryPayments = Color(0xFF10B981);
  static const categoryUpi = Color(0xFF14B8A6);
  static const categoryShopping = Color(0xFFF59E0B);
  static const categoryTravel = Color(0xFF3B82F6);
  static const categoryBills = Color(0xFFEF4444);
  static const categoryDocuments = Color(0xFF8B5CF6);
  static const categoryOtp = Color(0xFFF97316);
  static const categoryAddress = Color(0xFFEC4899);
  static const categoryNotes = Color(0xFF6366F1);
  static const categorySocial = Color(0xFF06B6D4);
  static const categoryOther = Color(0xFF64748B);

  /// Every category color keyed by the canonical category name.
  ///
  /// Kept in sync with `CategorizationService.knownCategories`; screens use
  /// this map so a new category only needs one entry here.
  static const Map<String, Color> categoryColors = {
    'OTP Screenshots': categoryOtp,
    'UPI Receipts': categoryUpi,
    'Travel Tickets': categoryTravel,
    'Documents': categoryDocuments,
    'Bills': categoryBills,
    'Shopping': categoryShopping,
    'Payments': categoryPayments,
    'Social Media': categorySocial,
    'Addresses': categoryAddress,
    'Notes': categoryNotes,
    'Other': categoryOther,
  };

  /// The semantic status color for a 0..1 [ratio] in the current
  /// [brightness]: light mode uses the darkened status hues so text and icons
  /// painted in it pass AA on white cards.
  static Color statusForRatio(double ratio, Brightness brightness) {
    final light = brightness == Brightness.light;
    // NaN/Infinity comparisons are all false, which used to fall through to
    // the green "healthy" branch; an unknown ratio reads as "check it" amber.
    if (!ratio.isFinite) return light ? lightWarning : warning;
    if (ratio >= 0.9) return light ? lightError : error;
    if (ratio >= 0.7) return light ? lightWarning : warning;
    return light ? lightSuccess : success;
  }

  /// Color for [category], falling back to [categoryOther] for unknown names.
  ///
  /// Lookup is trimmed and case-insensitive: rows enriched by older builds
  /// stored `bills`/`BILLS`, which used to paint the generic Other grey even
  /// though the category screen showed them as Bills.
  static Color forCategory(String? category) {
    final key = category?.trim();
    if (key == null || key.isEmpty) return categoryOther;
    final exact = categoryColors[key];
    if (exact != null) return exact;
    final lower = key.toLowerCase();
    for (final entry in categoryColors.entries) {
      if (entry.key.toLowerCase() == lower) return entry.value;
    }
    return categoryOther;
  }

  /// Success tone for the active [brightness]. Widgets that paint success
  /// text or icons on a card must not use the dark-mode [success] directly:
  /// its bright green only clears AA on dark surfaces.
  static Color successFor(Brightness brightness) =>
      brightness == Brightness.light ? lightSuccess : success;

  /// Warning/error counterparts of [successFor].
  static Color warningFor(Brightness brightness) =>
      brightness == Brightness.light ? lightWarning : warning;

  static Color errorFor(Brightness brightness) =>
      brightness == Brightness.light ? lightError : error;

  /// The semantic status color for a 0..1 [ratio] of a budget or quota.
  ///
  /// Green under 70%, amber up to 90%, red beyond — the same thresholds the
  /// dashboard uses for its progress bars. [brightness] selects the mode-aware
  /// hue: the dark-mode red only clears AA on dark surfaces, so light-mode
  /// callers must pass [Brightness.light] or they paint 4.0:1 text.
  static Color forRatio(double ratio, [Brightness brightness = Brightness.dark]) =>
      statusForRatio(ratio, brightness);

  /// The dark-mode surface stack, from the page background up to the most
  /// elevated card. Index 0 is the page, the last entry the highest layer.
  static const List<Color> darkSurfaceStack = [
    background,
    surface,
    card,
    elevated,
  ];

  /// The light-mode counterpart of [darkSurfaceStack].
  static const List<Color> lightSurfaceStack = [
    lightBackground,
    lightSurface,
    lightCard,
    lightElevated,
  ];
}

/// Brightness-aware helpers over a surface colour.
extension SurfaceContrast on Color {
  /// True when the surface is light enough to warrant dark ink.
  bool get prefersDarkInk => computeLuminance() > 0.5;

  /// A contrasting hairline for a divider drawn on this surface.
  Color get hairline => prefersDarkInk
      ? Colors.black.withValues(alpha: 0.12)
      : Colors.white.withValues(alpha: 0.12);
}
