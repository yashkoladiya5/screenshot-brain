/// Non-mutating helpers for [List]: guarded lookups, de-duplication,
/// separators, chunking, stable sorting, append/remove copies and zipping.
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

  /// A copy with [element] appended, leaving the original untouched.
  List<T> plus(T element) => <T>[...this, element];

  /// A copy with every occurrence of [element] removed.
  List<T> minus(T element) => where((e) => e != element).toList();

  /// Pairs elements with [other], stopping at the shorter of the two lists.
  Iterable<R> zip<U, R>(List<U> other, R Function(T a, U b) transform) sync* {
    final left = iterator;
    final right = other.iterator;
    while (left.moveNext() && right.moveNext()) {
      yield transform(left.current, right.current);
    }
  }
}

/// Numeric helpers for lists of [num]: moving averages, null-safe min/max,
/// totals, 0..1 normalisation and share calculations, and pagination that
/// never divides by zero on an all-zero or non-finite input.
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
      final incoming = this[i].toDouble();
      sum += incoming.isFinite ? incoming : 0.0;
      if (i >= window) {
        final outgoing = this[i - window].toDouble();
        sum -= outgoing.isFinite ? outgoing : 0.0;
      }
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
      if (!value.isFinite) continue;
      sum += value;
      if (!sum.isFinite) return 0;
    }
    return sum;
  }

  /// Normalises every value into `0..1` relative to the list's own range.
  ///
  /// Returns all zeros when every value is identical, which keeps chart
  /// bars flat instead of dividing by zero. Non-finite entries (NaN or an
  /// infinity from a corrupt OCR parse) do not participate in the range and
  /// fold to zero, so one bad row cannot turn every chart bar into NaN.
  List<double> normalized() {
    if (isEmpty) return const <double>[];
    num? low;
    num? high;
    for (final value in this) {
      if (!value.isFinite) continue;
      low = low == null || value < low ? value : low;
      high = high == null || value > high ? value : high;
    }
    if (low == null || high == null) return List<double>.filled(length, 0);
    final span = high - low;
    if (span == 0) return List<double>.filled(length, 0);
    return [
      for (final value in this) value.isFinite ? (value - low) / span : 0.0,
    ];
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
    return [for (final value in this) value.isFinite ? value / total : 0.0];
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
}
