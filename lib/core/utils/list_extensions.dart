extension ListExtensions<T> on List<T> {
  /// Returns the element at the given index if it exists, otherwise returns null.
  T? elementAtOrNull(int index) {
    if (index < 0 || index >= length) return null;
    return this[index];
  }

  /// Returns a new list with unique elements based on the provided selector.
  List<T> uniqueBy<K>(K Function(T) selector) {
    final seen = <K>{};
    return where((element) => seen.add(selector(element))).toList();
  }

  /// Separates the list by the given separator builder.
  List<T> separatedBy(T Function(int index) separatorBuilder) {
    if (isEmpty) return this;
    final result = <T>[];
    for (var i = 0; i < length; i++) {
      result.add(this[i]);
      if (i < length - 1) {
        result.add(separatorBuilder(i));
      }
    }
    return result;
  }

  /// Splits the list into consecutive batches of at most [size] elements.
  ///
  /// The last chunk may be shorter. Throws if [size] is not positive.
  /// `[1, 2, 3, 4, 5].chunkBy(2)` -> `[[1, 2], [3, 4], [5]]`.
  List<List<T>> chunkBy(int size) {
    assert(size > 0, 'chunkBy requires a positive size, got $size');
    // The assert is stripped in release builds; a zero size would make the
    // loop below spin forever (start += 0), so bail out explicitly too.
    if (size <= 0) return <List<T>>[];
    final chunks = <List<T>>[];
    for (var start = 0; start < length; start += size) {
      final end = start + size > length ? length : start + size;
      chunks.add(sublist(start, end));
    }
    return chunks;
  }

  /// Keeps the first occurrence for every key produced by [keySelector].
  ///
  /// Similar to [uniqueBy] but with an ecosystem-familiar name and a
  /// guaranteed stable (first-wins) choice.
  List<T> distinctBy<K>(K Function(T element) keySelector) {
    final seen = <K>{};
    final result = <T>[];
    for (final element in this) {
      if (seen.add(keySelector(element))) result.add(element);
    }
    return result;
  }

  /// The second element, or null when there are fewer than two items.
  T? get secondOrNull => length > 1 ? this[1] : null;

  /// A copy sorted by [keySelector], leaving the original untouched.
  ///
  /// `[3, 1, 2].sortedBy((e) => e)` -> `[1, 2, 3]`; pass
  /// `descending: true` for reverse order.
  List<T> sortedBy<K extends Comparable<K>>(
    K Function(T element) keySelector, {
    bool descending = false,
  }) {
    final copy = List<T>.of(this);
    copy.sort((a, b) {
      final order = keySelector(a).compareTo(keySelector(b));
      return descending ? -order : order;
    });
    return copy;
  }

  /// The last [count] elements, or the whole list when it is shorter.
  /// Returns an empty list for a non-positive [count].
  List<T> takeLast(int count) {
    if (count <= 0) return <T>[];
    if (count >= length) return List<T>.of(this);
    return sublist(length - count);
  }

  /// A copy with [element] appended, leaving the original untouched.
  List<T> plus(T element) => <T>[...this, element];

  /// A copy with every occurrence of [element] removed.
  List<T> minus(T element) => where((e) => e != element).toList();

  /// A copy with [element] at [index] replaced; out-of-range indexes return
  /// an unchanged copy instead of throwing.
  List<T> replacedAt(int index, T element) {
    if (index < 0 || index >= length) return List<T>.of(this);
    final copy = List<T>.of(this);
    copy[index] = element;
    return copy;
  }

  /// Pairs elements with [other], stopping at the shorter of the two lists.
  Iterable<R> zip<U, R>(List<U> other, R Function(T a, U b) transform) sync* {
    final left = iterator;
    final right = other.iterator;
    while (left.moveNext() && right.moveNext()) {
      yield transform(left.current, right.current);
    }
  }
}

extension NumListExtensions<T extends num> on List<T> {
  /// Trailing moving average over a sliding [window], averaging over the
  /// available elements at the start (the window grows to full size).
  ///
  /// `[1, 2, 3, 4].movingAverage(2)` -> `[1.0, 1.5, 2.5, 3.5]`.
  List<double> movingAverage(int window) {
    assert(window > 0, 'movingAverage requires a positive window, got $window');
    // Release-safe guard: a zero window would divide by zero and a negative
    // one would read out of bounds. Empty input has no averages to emit.
    if (window <= 0 || isEmpty) return <double>[];
    // Rolling sum keeps this O(n) instead of re-summing the window at every
    // index, which matters for month-long expense/spend series.
    final result = <double>[];
    var sum = 0.0;
    for (var i = 0; i < length; i++) {
      sum += this[i];
      if (i >= window) sum -= this[i - window];
      final count = i + 1 < window ? i + 1 : window;
      result.add(sum / count);
    }
    return result;
  }

  /// Largest value, or `null` when the list is empty.
  T? get maxOrNull {
    if (isEmpty) return null;
    var best = first;
    for (var i = 1; i < length; i++) {
      if (this[i] > best) best = this[i];
    }
    return best;
  }

  /// Smallest value, or `null` when the list is empty.
  T? get minOrNull {
    if (isEmpty) return null;
    var best = first;
    for (var i = 1; i < length; i++) {
      if (this[i] < best) best = this[i];
    }
    return best;
  }

  /// Sum of all values; `0` when empty.
  ///
  /// Accumulates as `num` so a `List<int>` still returns an `int` total.
  num get total {
    num sum = 0;
    for (final value in this) {
      sum += value;
    }
    return sum;
  }

  /// Average of all values; `0` when empty.
  double get average => isEmpty ? 0 : total / length;

  /// Normalises every value into `0..1` relative to the list's own range.
  ///
  /// Returns all zeros when every value is identical, which keeps chart
  /// bars flat instead of dividing by zero.
  List<double> normalized() {
    final low = minOrNull;
    final high = maxOrNull;
    if (low == null || high == null) return const <double>[];
    final span = high - low;
    if (span == 0) return List<double>.filled(length, 0);
    return [for (final value in this) (value - low) / span];
  }

  /// The arithmetic median; `0` when empty. An even-length list averages the
  /// two middle values, so it matches what a reader expects from the label.
  double get median {
    if (isEmpty) return 0;
    final sorted = <num>[...this]..sort();
    final mid = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[mid].toDouble();
    return (sorted[mid - 1] + sorted[mid]) / 2;
  }

  /// Every value as a share of [total] (0..1); an all-zero list returns
  /// all zeros instead of dividing by zero.
  ///
  /// A non-finite total (NaN/Infinity from a corrupted OCR parse) and
  /// non-finite entries are folded to zero rather than propagating NaN into
  /// chart slices.
  List<double> sharesOf(num total) {
    if (!total.isFinite || total <= 0) {
      return List<double>.filled(length, 0);
    }
    return [
      for (final value in this) value.isFinite ? value / total : 0.0,
    ];
  }

  /// The element appearing most often, or `null` when empty. Ties resolve to
  /// the value seen first, which keeps the label stable between rebuilds.
  T? get modeOrNull {
    if (isEmpty) return null;
    final counts = <T, int>{};
    T? best;
    var bestCount = 0;
    for (final value in this) {
      final next = (counts[value] ?? 0) + 1;
      counts[value] = next;
      if (next > bestCount) {
        best = value;
        bestCount = next;
      }
    }
    return best;
  }

  /// The list split into pages of [size]; the last page holds the remainder.
  ///
  /// A non-positive [size] yields a single page containing everything. An
  /// empty list yields no pages at all: `[[]]` made paginated views believe
  /// there was one (empty) page to render instead of showing the empty state.
  List<List<T>> chunk(int size) {
    if (isEmpty) return <List<T>>[];
    if (size <= 0) return <List<T>>[toList()];
    return [
      for (var i = 0; i < length; i += size)
        sublist(i, i + size > length ? length : i + size),
    ];
  }

  /// A list with [element] inserted at [index], clamped into range so a
  /// stale index cannot throw.
  List<T> insertAt(int index, T element) {
    final target = index.clamp(0, length);
    return <T>[...sublist(0, target), element, ...sublist(target)];
  }
}

/// Safe-order helpers for lists rebuilt from storage where index drift is
/// common.
extension ReorderGuards<T> on List<T> {
  /// A copy with the element at [from] moved to [to], both clamped into range;
  /// returns an unchanged copy when either index is out of bounds.
  List<T> movedSafely(int from, int to) {
    if (isEmpty || from < 0 || from >= length) return toList();
    final target = to.clamp(0, length - 1);
    final copy = toList();
    final element = copy.removeAt(from);
    copy.insert(target, element);
    return copy;
  }

  /// True when every element is non-null (for lists typed with nullable
  /// entries) — used to gate bulk actions.
  bool get isFullyPopulated => every((element) => element != null);
}
