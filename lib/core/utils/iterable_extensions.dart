extension IterableExtensions<T> on Iterable<T> {
  /// Maps each element along with its index.
  Iterable<R> mapIndexed<R>(R Function(int index, T item) f) sync* {
    var index = 0;
    for (final item in this) {
      yield f(index, item);
      index++;
    }
  }

  /// Groups elements by a key returned by the provided function.
  Map<K, List<T>> groupBy<K>(K Function(T item) keyFunction) {
    final map = <K, List<T>>{};
    for (final element in this) {
      final key = keyFunction(element);
      map.putIfAbsent(key, () => []).add(element);
    }
    return map;
  }

  /// Returns the first element matching the predicate, or null if none is found.
  T? firstWhereOrNull(bool Function(T element) test) {
    for (final element in this) {
      if (test(element)) {
        return element;
      }
    }
    return null;
  }

  /// The element with the largest [keySelector] value, or null when empty.
  /// Ties keep the first element, so the result is stable.
  T? maxBy<K extends Comparable<K>>(K Function(T element) keySelector) {
    T? best;
    K? bestKey;
    for (final element in this) {
      final key = keySelector(element);
      if (bestKey == null || key.compareTo(bestKey) > 0) {
        best = element;
        bestKey = key;
      }
    }
    return best;
  }

  /// The element with the smallest [keySelector] value, or null when empty.
  T? minBy<K extends Comparable<K>>(K Function(T element) keySelector) {
    T? best;
    K? bestKey;
    for (final element in this) {
      final key = keySelector(element);
      if (bestKey == null || key.compareTo(bestKey) < 0) {
        best = element;
        bestKey = key;
      }
    }
    return best;
  }

  /// Splits into `(matching, rest)` in a single pass.
  (List<T>, List<T>) partition(bool Function(T element) test) {
    final yes = <T>[];
    final no = <T>[];
    for (final element in this) {
      (test(element) ? yes : no).add(element);
    }
    return (yes, no);
  }

  /// Groups by [keySelector] and sums [valueSelector] per group.
  ///
  /// Int sums stay `int`, mixed int/double sums widen to `double` via
  /// normal Dart num arithmetic. Typical use: total spend per category.
  Map<K, num> groupBySum<K>(
    K Function(T element) keySelector,
    num Function(T element) valueSelector,
  ) {
    final result = <K, num>{};
    for (final element in this) {
      final key = keySelector(element);
      result[key] = (result[key] ?? 0) + valueSelector(element);
    }
    return result;
  }

  /// Groups by [keySelector] and keeps the first element per group.
  ///
  /// Useful for de-duplicating a feed while preserving its original order.
  Map<K, T> associateBy<K>(K Function(T element) keySelector) {
    final result = <K, T>{};
    for (final element in this) {
      result.putIfAbsent(keySelector(element), () => element);
    }
    return result;
  }

  /// The top [count] elements by [keySelector], descending; fewer when the
  /// source is smaller. Never mutates the receiver.
  List<T> topBy<K extends Comparable<K>>(
    K Function(T element) keySelector, {
    int count = 3,
  }) {
    if (count <= 0) return <T>[];
    final sorted = toList()
      ..sort((a, b) => keySelector(b).compareTo(keySelector(a)));
    return sorted.length > count ? sorted.sublist(0, count) : sorted;
  }

  /// Groups by [keySelector] and sorts each group's items by [compare].
  Map<K, List<T>> groupBySorted<K>(
    K Function(T element) keySelector,
    int Function(T a, T b) compare,
  ) {
    final grouped = groupBy(keySelector);
    for (final entry in grouped.entries) {
      entry.value.sort(compare);
    }
    return grouped;
  }

}
