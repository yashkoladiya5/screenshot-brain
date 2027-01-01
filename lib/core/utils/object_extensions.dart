/// Kotlin-style scope functions on any object: [let], [also], [takeIf] and
/// [takeUnless].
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

/// Null-aware helpers for any nullable object: [letIfNotNull], [orElse],
/// [isNull]/[isNotNull], [mapOr], [onNull], [asOrNull] and [isIn].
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

  /// Maps the value when present, otherwise returns [fallback].
  ///
  /// Saves the `x == null ? fallback : f(x)` dance at call sites that need a
  /// non-null result, e.g. `expense?.merchant.mapOr('Unknown')`.
  R mapOr<R>(R Function(T value) transform, R fallback) {
    final value = this;
    return value == null ? fallback : transform(value);
  }

  /// Runs [block] when the value is null, then returns the value unchanged.
  ///
  /// Handy for logging a missing record without breaking a chain.
  T? onNull(void Function() block) {
    if (this == null) block();
    return this;
  }

  /// The value cast to [R] when it is an instance of [R], else `null`.
  R? asOrNull<R>() => this is R ? this as R : null;

  /// True when this value is one of [candidates].
  bool isIn(Iterable<T> candidates) => candidates.contains(this);
}

/// A three-way null-coalescing helper for nullable objects.
extension NullableObjectCoalesceExtensions<T extends Object> on T? {
  /// The first non-null among this value, [a] and [b]; null when all are.
  T? firstNonNull(T? a, [T? b]) => this ?? a ?? b;
}
