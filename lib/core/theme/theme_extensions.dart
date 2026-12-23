import 'package:flutter/material.dart';

import 'app_colors.dart';

class ScreenshotBrainThemeExtension
    extends ThemeExtension<ScreenshotBrainThemeExtension> {
  final Color background;
  final Color surface;
  final Color card;
  final Color elevated;
  final Color border;
  final Color borderLight;
  final Color success;
  final Color successContainer;
  final Color warning;
  final Color warningContainer;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color textInverse;
  final Color primaryDim;
  final Color secondaryDim;
  final Color shimmerBase;
  final Color shimmerHighlight;

  /// Dark-palette instance used when a widget is hosted under a theme that
  /// does not carry the extension (widget tests, previews, embeds). Without
  /// it, every `context.sb` read in such a host crashed on a null-check; with
  /// it those hosts render with the shipped dark palette instead.
  static const ScreenshotBrainThemeExtension fallback =
      ScreenshotBrainThemeExtension(
        background: AppColors.background,
        surface: AppColors.surface,
        card: AppColors.card,
        elevated: AppColors.elevated,
        border: AppColors.border,
        borderLight: AppColors.borderLight,
        success: AppColors.success,
        successContainer: AppColors.successContainer,
        warning: AppColors.warning,
        warningContainer: AppColors.warningContainer,
        textPrimary: AppColors.textPrimary,
        textSecondary: AppColors.textSecondary,
        textTertiary: AppColors.textTertiary,
        textInverse: AppColors.textInverse,
        primaryDim: AppColors.primaryDim,
        secondaryDim: AppColors.secondaryDim,
        shimmerBase: AppColors.shimmerBase,
        shimmerHighlight: AppColors.shimmerHighlight,
      );

  const ScreenshotBrainThemeExtension({
    required this.background,
    required this.surface,
    required this.card,
    required this.elevated,
    required this.border,
    required this.borderLight,
    required this.success,
    required this.successContainer,
    required this.warning,
    required this.warningContainer,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.textInverse,
    required this.primaryDim,
    required this.secondaryDim,
    required this.shimmerBase,
    required this.shimmerHighlight,
  });

  @override
  ThemeExtension<ScreenshotBrainThemeExtension> copyWith({
    Color? background,
    Color? surface,
    Color? card,
    Color? elevated,
    Color? border,
    Color? borderLight,
    Color? success,
    Color? successContainer,
    Color? warning,
    Color? warningContainer,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? textInverse,
    Color? primaryDim,
    Color? secondaryDim,
    Color? shimmerBase,
    Color? shimmerHighlight,
  }) {
    return ScreenshotBrainThemeExtension(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      card: card ?? this.card,
      elevated: elevated ?? this.elevated,
      border: border ?? this.border,
      borderLight: borderLight ?? this.borderLight,
      success: success ?? this.success,
      successContainer: successContainer ?? this.successContainer,
      warning: warning ?? this.warning,
      warningContainer: warningContainer ?? this.warningContainer,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      textInverse: textInverse ?? this.textInverse,
      primaryDim: primaryDim ?? this.primaryDim,
      secondaryDim: secondaryDim ?? this.secondaryDim,
      shimmerBase: shimmerBase ?? this.shimmerBase,
      shimmerHighlight: shimmerHighlight ?? this.shimmerHighlight,
    );
  }

  @override
  ThemeExtension<ScreenshotBrainThemeExtension> lerp(
    ThemeExtension<ScreenshotBrainThemeExtension>? other,
    double t,
  ) {
    if (other is! ScreenshotBrainThemeExtension) return this;
    // Theme transitions can hand a NaN/out-of-range t to extensions when an
    // animation is cancelled; resolve it to a valid endpoint.
    final factor = t.isFinite ? t.clamp(0.0, 1.0) : 0.0;
    return ScreenshotBrainThemeExtension(
      background: Color.lerp(background, other.background, factor)!,
      surface: Color.lerp(surface, other.surface, factor)!,
      card: Color.lerp(card, other.card, factor)!,
      elevated: Color.lerp(elevated, other.elevated, factor)!,
      border: Color.lerp(border, other.border, factor)!,
      borderLight: Color.lerp(borderLight, other.borderLight, factor)!,
      success: Color.lerp(success, other.success, factor)!,
      successContainer: Color.lerp(
        successContainer,
        other.successContainer,
        factor,
      )!,
      warning: Color.lerp(warning, other.warning, factor)!,
      warningContainer: Color.lerp(
        warningContainer,
        other.warningContainer,
        factor,
      )!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, factor)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, factor)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, factor)!,
      textInverse: Color.lerp(textInverse, other.textInverse, factor)!,
      primaryDim: Color.lerp(primaryDim, other.primaryDim, factor)!,
      secondaryDim: Color.lerp(secondaryDim, other.secondaryDim, factor)!,
      shimmerBase: Color.lerp(shimmerBase, other.shimmerBase, factor)!,
      shimmerHighlight: Color.lerp(
        shimmerHighlight,
        other.shimmerHighlight,
        factor,
      )!,
    );
  }

  /// The elevation shadow for a card at [level] (0 rested, 1 hovered).
  ///
  /// Dark mode relies on surface colour rather than heavy shadows, so it
  /// keeps a faint ambient shadow; light mode needs a little more depth to
  /// separate white cards from the near-white background.
  List<BoxShadow> cardShadows(int level) {
    if (level <= 0) {
      return [
        BoxShadow(
          color: Colors.black.withValues(
            alpha: background.computeLuminance() > 0.5 ? 0.06 : 0.25,
          ),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ];
    }
    return [
      BoxShadow(
        color: Colors.black.withValues(
          alpha: background.computeLuminance() > 0.5 ? 0.12 : 0.40,
        ),
        blurRadius: 20,
        offset: const Offset(0, 8),
      ),
    ];
  }

  /// A tinted translucent surface built from [tint], e.g. for category
  /// chips and soft badges, at [alpha] opacity over the card colour.
  Color tinted(Color tint, {double alpha = 0.14}) => Color.alphaBlend(
    tint.withValues(alpha: alpha.isFinite ? alpha.clamp(0.0, 1.0) : 0.0),
    card,
  );

  /// True when [other] carries the same palette. Used by tests and by
  /// widgets that cache a palette across rebuilds.
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ScreenshotBrainThemeExtension &&
        other.background == background &&
        other.surface == surface &&
        other.card == card &&
        other.elevated == elevated &&
        other.border == border &&
        other.borderLight == borderLight &&
        other.success == success &&
        other.successContainer == successContainer &&
        other.warning == warning &&
        other.warningContainer == warningContainer &&
        other.textPrimary == textPrimary &&
        other.textSecondary == textSecondary &&
        other.textTertiary == textTertiary &&
        other.textInverse == textInverse &&
        other.primaryDim == primaryDim &&
        other.secondaryDim == secondaryDim &&
        other.shimmerBase == shimmerBase &&
        other.shimmerHighlight == shimmerHighlight;
  }

  @override
  int get hashCode => Object.hashAll([
    background,
    surface,
    card,
    elevated,
    border,
    borderLight,
    success,
    successContainer,
    warning,
    warningContainer,
    textPrimary,
    textSecondary,
    textTertiary,
    textInverse,
    primaryDim,
    secondaryDim,
    shimmerBase,
    shimmerHighlight,
  ]);
}

extension SbTheme on BuildContext {
  /// The app palette extension, falling back to [ScreenshotBrainThemeExtension.fallback]
  /// when the host theme does not carry it (tests, previews, embeds).
  ScreenshotBrainThemeExtension get sb =>
      sbOrNull ?? ScreenshotBrainThemeExtension.fallback;

  /// The app palette extension when present, null under a plain MaterialApp
  /// theme (widget tests, previews, embeds). Shared by the fallback getters
  /// below so none of them has to repeat the null-check.
  ScreenshotBrainThemeExtension? get sbOrNull =>
      Theme.of(this).extension<ScreenshotBrainThemeExtension>();

  /// Resolves one semantic tone from the app extension, falling back to the
  /// brightness-aware palette when the extension is absent. Every fallback
  /// getter shares this path so the "extension first, brightness second"
  /// contract has exactly one implementation.
  Color _semanticTone(Color? fromExtension, Color darkTone, Color lightTone) {
    if (fromExtension != null) return fromExtension;
    return Theme.of(this).colorScheme.brightness == Brightness.dark
        ? darkTone
        : lightTone;
  }

  /// Success container tone that also works when the widget is hosted under
  /// a plain MaterialApp theme (widget tests, previews, embeds) where the
  /// app extension is absent. Falls back to brightness-aware semantic tones
  /// instead of throwing on a null-check.
  Color get sbSuccessContainer => _semanticTone(
    sbOrNull?.successContainer,
    const Color(0xFF064E3B),
    const Color(0xFFD1FAE5),
  );

  /// Warning container tone with the same fallback contract as
  /// [sbSuccessContainer].
  Color get sbWarningContainer => _semanticTone(
    sbOrNull?.warningContainer,
    const Color(0xFF78350F),
    const Color(0xFFFEF3C7),
  );

  /// Success tone with the same fallback contract as [sbSuccessContainer].
  Color get sbSuccess => _semanticTone(
    sbOrNull?.success,
    const Color(0xFF10B981),
    const Color(0xFF059669),
  );

  /// Warning tone with the same fallback contract as [sbSuccessContainer].
  Color get sbWarning => _semanticTone(
    sbOrNull?.warning,
    const Color(0xFFF59E0B),
    const Color(0xFFD97706),
  );
}

/// Convenience accessors on the app's palette for common composite colours.
extension PaletteConvenience on ScreenshotBrainThemeExtension {
  /// The soft chip background for [status], derived from the card surface so
  /// it blends with both light and dark cards.
  Color chipFor(Color status) =>
      Color.alphaBlend(status.withValues(alpha: 0.14), card);

  /// The ink for text placed on [chipFor]'s fill: a darkened status colour on
  /// light cards, the raw status on dark ones so it stays legible.
  Color chipInkFor(Color status) => card.computeLuminance() > 0.5
      ? Color.alphaBlend(status.withValues(alpha: 0.7), const Color(0xFF000000))
      : status;
}
