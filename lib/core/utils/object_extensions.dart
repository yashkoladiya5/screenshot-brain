extension ObjectExtensions<T> on T {
  /// Kotlin-style `let` function.
  /// Executes the given function [block] with this value as its argument and returns its result.
  R let<R>(R Function(T) block) {
    return block(this);
  }

  /// Kotlin-style `also` function.
  /// Executes the given function [block] with this value as its argument and returns this value.
  T also(void Function(T) block) {
    block(this);
    return this;
  }

  /// Kotlin-style `takeIf`: this value when [predicate] holds, else null.
  ///
  /// Example: `query.takeIf((q) => q.isNotEmpty)`.
  T? takeIf(bool Function(T) predicate) => predicate(this) ? this : null;

  /// Kotlin-style `takeUnless`: this value unless [predicate] holds.
  T? takeUnless(bool Function(T) predicate) => predicate(this) ? null : this;
}

extension NullableObjectExtensions<T extends Object> on T? {
  /// Kotlin-style `let` for nullable objects.
  /// Executes the given function [block] only if the object is not null.
  ///
  /// The value is promoted by the null check, so no `as T` cast is needed —
  /// the previous cast was a no-op that only obscured the promotion.
  R? letIfNotNull<R>(R Function(T) block) {
    final value = this;
    if (value == null) return null;
    return block(value);
  }

  /// This value, or [fallback] when it is null.
  ///
  /// Unlike `??` this keeps the nullable type, so it composes with the other
  /// nullable helpers here: `maybeName.orElse('Unknown').letIfNotNull(...)`.
  T? orElse(T fallback) => this ?? fallback;

  /// True when this value is null.
  bool get isNull => this == null;

  /// True when this value is not null.
  bool get isNotNull => this != null;
}
