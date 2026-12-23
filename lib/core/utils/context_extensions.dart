import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../design/tokens.dart';

extension BuildContextExtensions on BuildContext {
  /// Quick access to the Theme.
  ThemeData get theme => Theme.of(this);

  /// Quick access to the ColorScheme.
  ColorScheme get colorScheme => Theme.of(this).colorScheme;

  /// Quick access to TextTheme.
  TextTheme get textTheme => Theme.of(this).textTheme;

  /// The brightness the app is currently rendering with (after the user's
  /// [ThemeMode] selection has been resolved by [MaterialApp]).
  Brightness get brightness => Theme.of(this).brightness;

  /// Whether the rendered theme is dark — mirrors the inline
  /// `Theme.of(context).brightness == Brightness.dark` checks screens use.
  bool get isDark => brightness == Brightness.dark;

  /// The rendered brightness expressed as a [ThemeMode] (useful when feeding
  /// APIs that expect a mode rather than a resolved brightness).
  ThemeMode get themeMode => isDark ? ThemeMode.dark : ThemeMode.light;

  /// Quick access to the full MediaQuery data.
  MediaQueryData get mediaQuery => MediaQuery.of(this);

  /// Quick access to MediaQuery sizing.
  Size get screenSize => MediaQuery.sizeOf(this);

  /// Quick access to MediaQuery screen width.
  double get screenWidth => MediaQuery.sizeOf(this).width;

  /// Quick access to MediaQuery screen height.
  double get screenHeight => MediaQuery.sizeOf(this).height;

  /// Quick access to view padding (e.g. for safe area insets).
  EdgeInsets get viewPadding => MediaQuery.viewPaddingOf(this);

  /// Checks if the keyboard is currently open by checking bottom view insets.
  bool get isKeyboardOpen => MediaQuery.viewInsetsOf(this).bottom > 0;

  /// Alias used by lightweight widgets that only import the extension barrel.
  bool get isKeyboardVisible => isKeyboardOpen;

  /// Horizontal padding that keeps content readable on tablets. Derived from
  /// the shared content-width token instead of a hardcoded 900/720 pair: the
  /// old formula jumped from 16 to 90 at a 900px viewport, which snapped the
  /// content column sideways mid-resize. Below the token width the shared
  /// minimum gutter applies; above it the remainder is split evenly so the
  /// column stays centered at [SBSizes.contentMaxWidth].
  double get readableHorizontalPadding => math.max(
    SBSpacing.lg,
    (screenWidth - SBSizes.contentMaxWidth) / 2,
  );

  /// Removes current focus (closes keyboard).
  void unfocus() => FocusScope.of(this).unfocus();

  /// Alias for [unfocus], kept for call sites on the extension barrel.
  void unfocusKeyboard() => unfocus();

  /// Bottom inset the keyboard currently occupies (0 when closed).
  double get keyboardHeight => MediaQuery.viewInsetsOf(this).bottom;

  /// Alias for [keyboardHeight] used by the extension barrel.
  double get keyboardInset => keyboardHeight;

  /// True on narrow phones where two-column layouts should collapse.
  bool get isCompactWidth => screenWidth < SBBreakpoints.compact;

  /// True on tablet-sized viewports (wide enough for two panes, not enough
  /// for the desktop rail).
  bool get isTabletWidth =>
      screenWidth >= SBBreakpoints.compact &&
      screenWidth < SBBreakpoints.expanded;

  /// True on tablets/desktop widths where side-by-side layouts fit.
  bool get isExpandedWidth => screenWidth >= SBBreakpoints.expanded;

  /// Horizontal page padding that grows with the viewport, so content does
  /// not hug the edges on tablets. Snapped to the shared spacing scale.
  double get pagePadding => isExpandedWidth
      ? SBSpacing.xxxl
      : (isCompactWidth ? SBSpacing.lg : SBSpacing.xxl);

  /// Top safe-area inset (status bar / notch).
  double get topInset => MediaQuery.paddingOf(this).top;

  /// Bottom safe-area inset (home indicator / gesture bar).
  double get bottomInset => MediaQuery.paddingOf(this).bottom;

  /// Padding for a screen body that respects both notches and the keyboard.
  EdgeInsets get safeBodyPadding => EdgeInsets.fromLTRB(
    pagePadding + viewPadding.left,
    viewPadding.top,
    pagePadding + viewPadding.right,
    viewPadding.bottom,
  );

  /// True on landscape phones, where vertical space is the scarce axis.
  bool get isLandscape => screenWidth > screenHeight;

  /// True when the viewport is short (e.g. landscape phone or split screen),
  /// so tall hero headers should shrink.
  bool get isShortViewport => screenHeight < 500;

  /// The content column width used by scrollable tab bodies: the viewport
  /// width minus the responsive [pagePadding] on both sides, capped at
  /// [SBSizes.contentMaxWidth] so wide windows keep a readable measure.
  double get contentMaxWidth {
    final available = screenWidth - pagePadding * 2;
    if (available < 0) return 0;
    return available > SBSizes.contentMaxWidth
        ? SBSizes.contentMaxWidth
        : available;
  }

  /// Safe-area-aware padding that also reserves the keyboard inset, for
  /// screens where the focused field would otherwise sit under the keyboard.
  EdgeInsets get insetsWithKeyboard => EdgeInsets.fromLTRB(
    viewPadding.left,
    viewPadding.top,
    viewPadding.right,
    viewPadding.bottom + keyboardHeight,
  );

  /// Shows a floating snackbar, replacing any snackbar already on screen so
  /// rapid actions do not queue up behind each other.
  void showSnack(String message, {bool isError = false}) {
    final messenger = ScaffoldMessenger.maybeOf(this);
    if (messenger == null) return;
    // Screen-reader users need time to hear the message; the default three
    // seconds routinely expires mid-announcement.
    final accessible = MediaQuery.maybeAccessibleNavigationOf(this) ?? false;
    messenger
      // Clear the queue, not just the visible bar: `hideCurrentSnackBar`
      // leaves queued messages behind, so rapid actions still played one
      // after another despite this method's "replace" contract.
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            // Error snackbars paint the red container, so the content must
            // switch to the matching on-error ink; the theme default is the
            // normal surface text and fails contrast there.
            style: isError ? TextStyle(color: colorScheme.onError) : null,
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? colorScheme.error : null,
          duration: isError
              ? Duration(seconds: accessible ? 8 : 4)
              : Duration(seconds: accessible ? 6 : 3),
        ),
      );
  }

  /// Shows an error-toned floating snackbar with a retry action that runs
  /// [onRetry]. Errors benefit from a way out rather than a timed dismiss.
  void showErrorSnack(String message, {VoidCallback? onRetry}) {
    final messenger = ScaffoldMessenger.maybeOf(this);
    if (messenger == null) return;
    final accessible = MediaQuery.maybeAccessibleNavigationOf(this) ?? false;
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message, style: TextStyle(color: colorScheme.onError)),
          behavior: SnackBarBehavior.floating,
          backgroundColor: colorScheme.error,
          duration: onRetry == null
              ? Duration(seconds: accessible ? 8 : 4)
              : Duration(seconds: accessible ? 12 : 6),
          action: onRetry == null
              ? null
              : SnackBarAction(
                  label: 'Retry',
                  // ignore: deprecated_member_use
                  textColor: colorScheme.onError,
                  onPressed: onRetry,
                ),
        ),
      );
  }
}
