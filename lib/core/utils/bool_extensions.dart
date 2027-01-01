/// Optional-style helpers on [bool]: conversions (`toInt`, `toYesNo`,
/// `toOnOff`), conditional selection (`fold`, `thenV`, `select`), toggling
/// (`toggle`, `flipIf`) and simple logical combinators (`implies`, `and`,
/// `or`).
extension BoolExtensions on bool {
  /// Converts the boolean to an integer (true = 1, false = 0).
  int toInt() => this ? 1 : 0;

  /// Returns [onTrue] if true, otherwise [onFalse].
  T fold<T>(T onTrue, T onFalse) {
    return this ? onTrue : onFalse;
  }

  /// Returns the string "Yes" if true, "No" if false.
  String toYesNo() => this ? 'Yes' : 'No';

  /// Returns the string "On" if true, "Off" if false.
  String toOnOff() => this ? 'On' : 'Off';

  /// Toggles the current boolean value.
  bool toggle() => !this;

  /// Returns [value] when this boolean is true.
  ///
  /// When false, returns [orElse]; if [orElse] is missing or not a [T],
  /// a [StateError] is thrown. For nullable [T] a null [orElse] is valid.
  ///
  /// Example: `true.thenV(5)` -> `5`, `false.thenV(5, orElse: 6)` -> `6`.
  T thenV<T>(T value, {T? orElse}) {
    if (this) return value;
    if (orElse is T) return orElse;
    throw StateError(
      'thenV called on `false` without a non-null orElse of type $T',
    );
  }

  /// Flips the value only when [condition] is true, otherwise keeps it.
  ///
  /// Handy for "toggle if enabled" style state updates:
  /// `visible = visible.flipIf(userCanToggle)`.
  bool flipIf(bool condition) => condition ? !this : this;

  /// Returns [value] when true, otherwise null. Lets callers build optional
  /// widget arguments without an `if` in the argument list.
  T? whenTrue<T>(T value) => this ? value : null;

  /// Returns [value] when false, otherwise null.
  T? whenFalse<T>(T value) => this ? null : value;

  /// Logical implication: `a.implies(b)` is equivalent to `!a || b`.
  ///
  /// Useful for validation rules such as
  /// `hasReceipt.implies(receiptPath != null)`.
  bool implies(bool other) => !this || other;

  /// Returns [value] when true, otherwise [fallback].
  ///
  /// Unlike [thenV] this never throws: a missing fallback simply yields null
  /// for nullable call sites.
  T? select<T>(T value, {T? fallback}) => this ? value : fallback;

  /// True when both this and [other] are true (readability alias for `&&`
  /// in long validation chains).
  bool and(bool other) => this && other;

  /// True when either this or [other] is true.
  bool or(bool other) => this || other;
}

/// Null-tolerant readers for [bool]: defaults (`orFalse`, `orTrue`, `or`),
/// paired widget-state selection (`pair`) and a readable `equals`.
extension NullableBoolExtensions on bool? {
  /// Safely returns false if the boolean is null.
  bool get orFalse => this ?? false;

  /// Safely returns true if the boolean is null.
  bool get orTrue => this ?? true;

  /// Returns [fallback] when null, otherwise the wrapped value.
  bool or(bool fallback) => this ?? fallback;

  /// Returns [enabled] when true and [disabled] when false, for building
  /// paired widget states (icon, label, colour) without ternaries.
  T pair<T>(T enabled, T disabled) => orFalse ? enabled : disabled;

  /// True when this boolean equals [other]; reads better than `==` inside
  /// a chain of named predicate checks.
  bool equals(bool other) => this == other;
}

/// Tri-state helpers for nullable settings values restored from storage.
extension NullableBoolSetting on bool? {
  /// True only when explicitly true (null is treated as off).
  bool get isExplicitlyOn => this == true;

  /// This value as an on/off label with a custom fallback for null.
  String labelOr(String fallback) =>
      this == null ? fallback : (this! ? 'On' : 'Off');
}
