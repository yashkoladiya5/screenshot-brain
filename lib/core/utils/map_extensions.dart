extension MapExtensions<K, V> on Map<K, V> {
  /// Safely gets a value of type T from the map, or null if it doesn't exist or is the wrong type.
  T? getAs<T>(K key) {
    final value = this[key];
    if (value is T) {
      return value;
    }
    return null;
  }

  /// Removes all null values from the map.
  Map<K, V> compact() {
    final newMap = <K, V>{};
    forEach((key, value) {
      if (value != null) {
        newMap[key] = value;
      }
    });
    return newMap;
  }

  /// Builds a new map with keys transformed by [transform].
  ///
  /// When two keys map to the same new key, the later entry wins unless
  /// [onCollision] is given, which chooses between the existing and the
  /// incoming value. Iteration order of the source map decides "later".
  Map<K2, V> mapKeys<K2>(
    K2 Function(K key, V value) transform, {
    V Function(V existing, V incoming)? onCollision,
  }) {
    final result = <K2, V>{};
    forEach((key, value) {
      final newKey = transform(key, value);
      if (onCollision != null && result.containsKey(newKey)) {
        result[newKey] = onCollision(result[newKey] as V, value);
      } else {
        result[newKey] = value;
      }
    });
    return result;
  }

  /// Builds a new map with the same keys and values transformed by [transform].
  Map<K, V2> mapValues<V2>(V2 Function(K key, V value) transform) {
    final result = <K, V2>{};
    forEach((key, value) {
      result[key] = transform(key, value);
    });
    return result;
  }

  /// Entries whose value satisfies [test].
  Map<K, V> filterValues(bool Function(K key, V value) test) {
    final result = <K, V>{};
    forEach((key, value) {
      if (test(key, value)) result[key] = value;
    });
    return result;
  }

  /// Entries whose key satisfies [test].
  Map<K, V> filterKeys(bool Function(K key) test) {
    final result = <K, V>{};
    forEach((key, value) {
      if (test(key)) result[key] = value;
    });
    return result;
  }

  /// The value for [key], or [fallback] when the key is absent or null.
  V orElse(K key, V fallback) => this[key] ?? fallback;

  /// Entries whose value satisfies [test].
  ///
  /// Unlike [filterValues] this keeps the original value type, so it can be
  /// chained into `sortByValue` or `invert` without a cast.
  Map<K, V> entriesWhere(bool Function(K key, V value) test) {
    final result = <K, V>{};
    forEach((key, value) {
      if (test(key, value)) result[key] = value;
    });
    return result;
  }

  /// How many entries satisfy [test].
  int countWhere(bool Function(K key, V value) test) {
    var count = 0;
    forEach((key, value) {
      if (test(key, value)) count++;
    });
    return count;
  }

  /// The first key whose value satisfies [test], or null when none does.
  ///
  /// Useful for reverse lookups such as "which category owns this colour".
  K? keyForValue(bool Function(V value) test) {
    for (final entry in entries) {
      if (test(entry.value)) return entry.key;
    }
    return null;
  }

  /// A copy of this map with [key] set to [value], or removed when [value]
  /// is null. Handy for immutable state updates in providers.
  Map<K, V> withEntry(K key, V? value) {
    final result = Map<K, V>.of(this);
    if (value == null) {
      result.remove(key);
    } else {
      result[key] = value;
    }
    return result;
  }

  /// Swaps keys and values.
  ///
  /// Duplicate values collapse into one key; the last entry wins unless
  /// [onCollision] chooses between the existing and incoming original key.
  Map<V, K> invert({K Function(K existing, K incoming)? onCollision}) {
    final result = <V, K>{};
    forEach((key, value) {
      if (onCollision != null && result.containsKey(value)) {
        result[value] = onCollision(result[value] as K, key);
      } else {
        result[value] = key;
      }
    });
    return result;
  }
}

extension ComparableValueMapExtensions<K, V extends Comparable<V>>
    on Map<K, V> {
  /// Returns a new map with entries ordered by their values.
  ///
  /// Insertion order of a Dart map is preserved, so the result of iterating
  /// this map follows the sorted order. Equal values break on the key's
  /// string form, making leaderboard rows deterministic instead of inheriting
  /// the source map's iteration order (`List.sort` is not stable).
  Map<K, V> sortByValue({bool descending = false}) {
    final entries = this.entries.toList();
    entries.sort((a, b) {
      final order = a.value.compareTo(b.value);
      if (order != 0) return descending ? -order : order;
      return a.key.toString().compareTo(b.key.toString());
    });
    return Map<K, V>.fromEntries(entries);
  }
}

extension SummableValueMapExtensions<K, V extends num> on Map<K, V> {
  /// The grand total of every value; `0` when the map is empty.
  num get total {
    num sum = 0;
    for (final value in values) {
      sum += value;
    }
    return sum;
  }

  /// The key with the largest value, or `null` when empty. Ties keep the
  /// first key encountered so labels stay stable between rebuilds.
  K? get topKey {
    K? best;
    V? bestValue;
    for (final entry in entries) {
      if (bestValue == null || entry.value > bestValue) {
        best = entry.key;
        bestValue = entry.value;
      }
    }
    return best;
  }

  /// Every value as a 0..1 share of the map's [total]; an all-zero map
  /// yields zeros instead of dividing by zero.
  Map<K, double> normalizedShares() {
    final sum = total;
    if (sum <= 0) return {for (final key in keys) key: 0.0};
    return {for (final entry in entries) entry.key: entry.value / sum};
  }
}

extension NullableMapValueExtensions<K, V> on Map<K, V> {
  /// The value at [key] when it is non-null, otherwise [fallback].
  V valueOr(K key, V fallback) => this[key] ?? fallback;

  /// A copy with every null-valued entry removed and the given entry added.
  Map<K, V> plus(K key, V value) => {...this, key: value};

  /// A copy with [keys] removed in one pass.
  Map<K, V> minusAll(Iterable<K> keys) {
    final drop = keys.toSet();
    return {
      for (final entry in entries)
        if (!drop.contains(entry.key)) entry.key: entry.value,
    };
  }
}

extension DeepMergeMapExtensions on Map<String, dynamic> {
  /// Recursively merges [other] into a copy of this map; values from
  /// [other] win, except when both sides hold a `Map<String, dynamic>`,
  /// in which case the nested maps are merged the same way.
  ///
  /// Suited for JSON-shaped settings documents. Lists are replaced whole.
  Map<String, dynamic> deepMerge(Map<String, dynamic> other) {
    final result = Map<String, dynamic>.of(this);
    other.forEach((key, value) {
      final existing = result[key];
      if (existing is Map<String, dynamic> && value is Map<String, dynamic>) {
        result[key] = existing.deepMerge(value);
      } else {
        result[key] = value;
      }
    });
    return result;
  }
}

/// Nested map helpers for the settings JSON document.
extension DeepSettingMaps on Map<String, dynamic> {
  /// The nested map at [key], or an empty map when missing or not a map.
  Map<String, dynamic> subMap(String key) {
    final value = this[key];
    return value is Map<String, dynamic> ? value : const {};
  }

  /// A copy with [path] (dot-separated) set to [value], creating intermediate
  /// maps as needed, for nested settings writes.
  Map<String, dynamic> withNested(String path, dynamic value) {
    final segments = path.split('.').where((s) => s.isNotEmpty).toList();
    if (segments.isEmpty) return this;
    // Recurse over the existing nested map, not over `this` at every level:
    // the previous version copied the root keys into every intermediate map
    // (`withNested('a.b', 1)` on `{x: 0}` produced `{a: {x: 0, b: 1}}` and
    // repeated the leak for deeper paths).
    Map<String, dynamic> build(
      Map<String, dynamic> current,
      List<String> remaining,
    ) {
      final head = remaining.first;
      if (remaining.length == 1) {
        return {...current, head: value};
      }
      final existing = current[head];
      final child = existing is Map<String, dynamic>
          ? existing
          : const <String, dynamic>{};
      return {...current, head: build(child, remaining.sublist(1))};
    }

    return build(this, segments);
  }
}
