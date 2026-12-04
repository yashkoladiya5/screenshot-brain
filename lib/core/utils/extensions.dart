import 'package:flutter/material.dart';

import 'string_extensions.dart';
import 'string_validators.dart';

/// Barrel over the app's core Dart extensions.
///
/// `export`s (not duplicate definitions) keep every extension single-homed in
/// its own library. In particular all `DateTime` behaviour comes from exactly
/// one extension — [DateTimeExtensions] in `date_extensions.dart` — so an
/// importer of this barrel can never hit an ambiguous extension member on
/// `DateTime`.
export 'date_extensions.dart';
export 'file_extensions.dart';
export 'int_extensions.dart';
export 'iterable_extensions.dart';
export 'list_extensions.dart';
export 'map_extensions.dart';
export 'string_casing_extensions.dart';
export 'string_extensions.dart';

/// Convenience members kept on the barrel for call sites that only import
/// this file.
///
/// Every member here delegates to the single-homed implementation rather than
/// re-implementing it, so the barrel can never drift from the canonical
/// behaviour (the previous `capitalized`/`truncated` copies did exactly that).
extension StringExtension on String {
  /// A true when the string is a non-blank, already-URL string (delegates to
  /// the canonical validator so links in notes and merchants agree with the
  /// form field that validates them).
  bool get isUrl => StringValidators.isValidUrl(this);

  /// Characters trimmed to [max] without leaving dangling whitespace or a
  /// split surrogate pair; empty when [max] is not positive.
  String limitTo(int max) {
    if (max <= 0) return '';
    if (length <= max) return this;
    var cut = max;
    if ((codeUnitAt(cut - 1) & 0xFC00) == 0xD800) cut -= 1;
    return substring(0, cut).trimRight();
  }

  /// Uppercases the first character and leaves the rest untouched.
  ///
  /// Delegates to [StringExtensions.capitalizeFirst] so casing rules live in
  /// one place.
  String get capitalized => capitalizeFirst();

  /// Truncates to 100 UTF-16 code units plus an ellipsis.
  ///
  /// The cut backs off by one unit when it would land inside a surrogate
  /// pair (emoji in screenshot OCR text is common), so the result never
  /// carries a dangling half that corrupts rendering or encoding. This is
  /// code-unit based on purpose: callers budget list-row width in UTF-16
  /// units, so [StringExtensions.truncateWithEllipsis] (rune based) would
  /// overshoot the budget for emoji-heavy OCR text.
  String get truncated {
    if (length <= 100) return this;
    var cut = 100;
    if ((codeUnitAt(cut - 1) & 0xFC00) == 0xD800) cut -= 1;
    return '${substring(0, cut)}...';
  }

  /// Strict address check shared with the form validators; `contains('@')`
  /// accepted `'@'`, `'a@@b.com'` and `'user@'`, which is never valid.
  bool get isEmail => StringValidators.isValidEmail(this);

  /// Strict phone check shared with the form validators: the legacy loose
  /// pattern accepted any 1-4 digit run plus digit-ish punctuation, so
  /// `'12'`, `'12345'` and `'0000.000000'` passed here while
  /// `ValidatorUtils.validatePhone` rejected the same strings. Delegates to
  /// [StringValidators.isValidPhone] (E.164 or 10-digit national), the same
  /// single source of truth as [isEmail] above.
  bool get isPhoneNumber => StringValidators.isValidPhone(this);
}

/// Screen-metric shortcuts for widgets that only import this barrel.
///
/// Delegates to `context_extensions.dart` semantics; kept here so lightweight
/// widgets do not need a second import.
extension ContextExtension on BuildContext {
  ThemeData get theme => Theme.of(this);
  TextTheme get textTheme => Theme.of(this).textTheme;
  ColorScheme get colorScheme => Theme.of(this).colorScheme;
  MediaQueryData get mediaQuery => MediaQuery.of(this);
  Size get screenSize => MediaQuery.of(this).size;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  /// `true` when the on-screen keyboard currently occupies space.
  bool get isKeyboardVisible => mediaQuery.viewInsets.bottom > 0;

  /// Height of the on-screen keyboard, `0` when it is closed.
  double get keyboardInset => mediaQuery.viewInsets.bottom;

  /// Horizontal padding that keeps content readable on tablets.
  double get readableHorizontalPadding =>
      screenSize.width >= 900 ? (screenSize.width - 720) / 2 : 16;

  /// Dismisses the focused field, if any.
  void unfocusKeyboard() => FocusScope.of(this).unfocus();
}
