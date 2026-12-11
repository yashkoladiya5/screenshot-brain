import 'string_validators.dart';

/// UTF-16 halves of a surrogate pair: a lead unit is always followed by its
/// trail unit, and cutting between the two yields an invalid string.
bool _isLeadSurrogate(int codeUnit) => (codeUnit & 0xFC00) == 0xD800;

bool _isTrailSurrogate(int codeUnit) => (codeUnit & 0xFC00) == 0xDC00;

extension StringExtensions on String {
  /// Capitalizes the first letter of the string, keeping the rest as-is.
  String capitalizeFirst() {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1)}';
  }

  /// Capitalizes the first letter of every word in the string.
  ///
  /// Separators (any whitespace run) are preserved verbatim, so
  /// `'a  b'` keeps its double space and `'foo\tbar'` its tab.
  String capitalizeWords() => splitMapJoin(
    RegExp(r'\s+'),
    onMatch: (m) => m[0]!,
    onNonMatch: (word) => word.capitalizeFirst(),
  );

  /// Checks if a string is a valid email.
  ///
  /// Delegates to [StringValidators.isValidEmail] so this getter and the form
  /// validator can never disagree: the previous local regex was unanchored at
  /// the tail (`'user@example.com<script>'` passed) and rejected characters
  /// that real addresses use (`'user+tag@example.com'`, `'a_b@x.com'`).
  bool get isValidEmail => StringValidators.isValidEmail(this);

  /// Truncates the string to the specified length and appends '...'
  ///
  /// [length] counts UTF-16 code units, but the cut backs off by one when it
  /// would land inside a surrogate pair — a dangling half is invalid text and
  /// corrupts whatever renders or encodes the result.
  String truncate(int length) {
    if (this.length <= length) return this;
    // A negative budget used to reach `substring(0, negative)` and throw.
    // Treat it like an empty prefix so truncation always returns a string.
    if (length <= 0) return '...';
    var cut = length;
    if (_isLeadSurrogate(codeUnitAt(cut - 1))) cut -= 1;
    return '${substring(0, cut)}...';
  }

  /// Collapses every run of whitespace into a single space and trims ends.
  ///
  /// `'  hello \t\n world ' -> 'hello world'`.
  String collapseWhitespace() => trim().replaceAll(RegExp(r'\s+'), ' ');

  /// True when the string is null, empty or only whitespace.
  bool get isBlank => trim().isEmpty;

  /// True when the string carries at least one non-whitespace character.
  bool get isNotBlank => !isBlank;

  /// The string, or [fallback] when it is blank. Keeps call sites free of
  /// `(value ?? '').trim().isEmpty ? ... : value` chains.
  String orFallback(String fallback) => isBlank ? fallback : this;

  /// First line of a multi-line string, trimmed. OCR text often starts with
  /// a header line that makes a good list title.
  String get firstLine {
    if (isEmpty) return this;
    final index = indexOf('\n');
    return (index < 0 ? this : substring(0, index)).trim();
  }

  /// Truncates to at most [maxRunes] code points and appends [ellipsis].
  ///
  /// Counting by runes (code points) instead of UTF-16 code units means an
  /// emoji in the kept portion is never cut into a dangling surrogate.
  /// Caveat: grapheme clusters drawn from several code points (skin-tone
  /// emoji, flags, combining marks) count as multiple runes, so a cluster
  /// may still be split between its members.
  String truncateWithEllipsis(int maxRunes, {String ellipsis = '…'}) {
    assert(maxRunes > 0, 'maxRunes must be positive, got $maxRunes');
    // `runes.take` throws for a negative count once asserts are stripped.
    if (maxRunes <= 0) return ellipsis;
    if (runes.length <= maxRunes) return this;
    final kept = String.fromCharCodes(runes.take(maxRunes));
    return '$kept$ellipsis';
  }

  /// Masks everything but the last [visibleSuffix] characters with
  /// [maskChar], e.g. card numbers: `'4111111111111234'.maskMiddle()`
  /// -> `'************1234'`. Strings no longer than the suffix stay intact.
  ///
  /// The boundary moves back a code unit when it would otherwise sit inside a
  /// surrogate pair, so the visible suffix is always whole characters.
  String maskMiddle({int visibleSuffix = 4, String maskChar = '*'}) {
    assert(visibleSuffix >= 0, 'visibleSuffix must not be negative');
    if (length <= visibleSuffix) return this;
    var start = length - visibleSuffix;
    if (start < length && _isTrailSurrogate(codeUnitAt(start))) start -= 1;
    return maskChar * start + substring(start);
  }

  /// Uppercased initials of the whitespace-separated words, at most
  /// [maxLength] of them. Words without a letter (digits, punctuation)
  /// are skipped: `'Rahul 123 Das'.initials()` -> `'RD'`.
  String initials({int maxLength = 2, String separator = ''}) {
    assert(maxLength > 0, 'maxLength must be positive, got $maxLength');
    final letterPattern = RegExp(r'\p{L}', unicode: true);
    final picked = <String>[];
    for (final word in split(RegExp(r'\s+'))) {
      if (picked.length >= maxLength) break;
      final match = letterPattern.firstMatch(word);
      if (match != null) picked.add(match.group(0)!.toUpperCase());
    }
    return picked.join(separator);
  }

  /// The string with [prefix] prepended only when it is not already there.
  ///
  /// Keeps `'₹' + amount` style formatting idempotent when a value is
  /// re-formatted after a round trip through storage.
  String ensurePrefix(String prefix) =>
      prefix.isEmpty || startsWith(prefix) ? this : '$prefix$this';

  /// The string with [suffix] appended only when it is not already there.
  String ensureSuffix(String suffix) =>
      suffix.isEmpty || endsWith(suffix) ? this : '$this$suffix';

  /// The substring between [start] and [end] markers, or null when either
  /// marker is missing or they appear out of order.
  ///
  /// Used to pull the amount out of OCR lines such as
  /// `'Total: ₹1,299 (incl. tax)'` without a bespoke regex per receipt.
  String? between(String start, String end) {
    final from = indexOf(start);
    if (from < 0) return null;
    final begin = from + start.length;
    final to = indexOf(end, begin);
    if (to < 0) return null;
    return substring(begin, to);
  }

  /// Splits on [separator] and trims each part, dropping empty parts.
  ///
  /// `'a, ,b'` -> `['a', 'b']`. Handy for comma-separated tags typed by a
  /// user, where stray spaces and trailing commas are common.
  List<String> splitTrimmed(String separator) {
    if (isEmpty) return const [];
    return split(separator)
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList(growable: false);
  }

  /// True when the string contains [other] ignoring case.
  bool containsIgnoreCase(String other) =>
      other.isEmpty || toLowerCase().contains(other.toLowerCase());

  /// The string repeated [count] times, or '' when [count] is not positive.
  ///
  /// Guards against the negative-count `RangeError` that `List.filled`
  /// based repetition throws when a computed count goes below zero.
  String repeat(int count) => count <= 0 ? '' : this * count;

  /// URL-safe ASCII slug: lowercased, alphanumeric runs joined by
  /// [separator], leading/trailing separators trimmed.
  ///
  /// Caveat: characters outside `a-z0-9` are dropped, not transliterated
  /// (`'Café' -> 'caf'`), so accented input loses information.
  String slugify({String separator = '-'}) {
    var slug = trim().toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9]+'),
      separator,
    );
    // An empty separator means "join the runs"; the trim loops below must not
    // run because `startsWith('')` is always true, so they would never exit.
    if (separator.isEmpty) return slug;
    while (slug.startsWith(separator)) {
      slug = slug.substring(separator.length);
    }
    while (slug.endsWith(separator)) {
      slug = slug.substring(0, slug.length - separator.length);
    }
    return slug;
  }

  /// The number of words separated by whitespace runs; 0 for a blank string.
  int get wordCount => isBlank ? 0 : trim().split(RegExp(r'\s+')).length;

  /// A reading-time estimate in minutes at ~200 words per minute, rounded up
  /// and never below 1 for any non-blank text.
  int get readingMinutes {
    final words = wordCount;
    if (words == 0) return 0;
    return (words / 200).ceil().clamp(1, 1 << 20);
  }

  /// Strips leading emoji / symbols commonly prefixed by OCR ("✓ Paid",
  /// "• Note") while keeping the words and internal punctuation intact.
  String stripLeadingSymbols() =>
      replaceFirst(RegExp(r'^[^\p{L}\p{N}]+', unicode: true), '').trim();

  /// Highlights every case-insensitive [match] of [query] by wrapping it in
  /// [start]/[end] markers. Used by search result rows where the list widget
  /// builds a TextSpan from the marked segments.
  String markMatches(
    String query, {
    String start = '\u0001',
    String end = '\u0002',
  }) {
    final needle = query.trim();
    if (needle.isEmpty) return this;
    // A case-insensitive RegExp handles Unicode case folding whose lowercase
    // form changes length (e.g. 'İ'), where index arithmetic on the lowercased
    // copy could slice the original at the wrong offsets.
    final pattern = RegExp(
      RegExp.escape(needle),
      caseSensitive: false,
      unicode: true,
    );
    return replaceAllMapped(pattern, (match) => '$start${match[0]}$end');
  }
}

/// Presentation helpers for OCR text snippets, shared by search rows and the
/// detail screen.
extension OcrTextPresentation on String {
  /// The first non-empty line, collapsed to a single line, or null when the
  /// text carries nothing to show.
  String? get firstMeaningfulLine {
    for (final line in split(RegExp(r'\r?\n'))) {
      final collapsed = line.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (collapsed.isNotEmpty) return collapsed;
    }
    return null;
  }

  /// A word-bounded snippet of at most [maxChars], centered on the first
  /// occurrence of [needle] when present. Falls back to a plain prefix.
  ///
  /// Both cut points back off by one code unit when they would split a
  /// surrogate pair, matching [limitSnippet]; a half-emoji at either edge is
  /// invalid text and corrupted the search result row that rendered it.
  String snippetAround(String needle, {int maxChars = 120}) {
    if (maxChars <= 0) return '';
    if (length <= maxChars) return this;
    final index = needle.isEmpty
        ? -1
        : toLowerCase().indexOf(needle.toLowerCase());
    if (index < 0) return limitSnippet(maxChars);
    var start = (index - maxChars ~/ 3).clamp(0, length);
    var end = (start + maxChars).clamp(0, length);
    if (start > 0 && _isTrailSurrogate(codeUnitAt(start))) start -= 1;
    if (end > 0 && end < length && _isTrailSurrogate(codeUnitAt(end))) end -= 1;
    final slice = substring(start, end).trim();
    return '${start > 0 ? '…' : ''}$slice${end < length ? '…' : ''}';
  }

  /// A prefix bounded to [maxChars] that never splits a surrogate pair.
  String limitSnippet(int maxChars) {
    if (maxChars <= 0) return '';
    if (length <= maxChars) return this;
    var cut = maxChars;
    if ((codeUnitAt(cut - 1) & 0xFC00) == 0xD800) cut -= 1;
    return '${substring(0, cut)}…';
  }
}

/// Query and label helpers for filter/search chips.
extension FilterLabelStrings on String {
  /// True when the string is a single short word suitable for a chip.
  bool get isChipSized => trim().split(' ').length <= 2 && trim().length <= 18;

  /// A de-duplicated, case-insensitive comparison key for chip lists.
  String get filterKey => trim().toLowerCase();

  /// This string with the query wrapped in brackets when it already contains
  /// the query, otherwise unchanged — a marker-based highlight primitive.
  ///
  /// The match is located with a case-insensitive [RegExp] rather than
  /// `indexOf` on the lowercased copy: Unicode case folding can change the
  /// length of the folded text (e.g. `İ`), which shifted the slice and
  /// corrupted the highlighted label.
  String markSelfAgainst(String query) {
    final needle = query.trim();
    if (needle.isEmpty) return this;
    final pattern = RegExp(
      RegExp.escape(needle),
      caseSensitive: false,
      unicode: true,
    );
    final match = pattern.firstMatch(this);
    if (match == null) return this;
    return '${substring(0, match.start)}[${match[0]}]'
        '${substring(match.end)}';
  }
}

/// Truncation helpers tailored to the two places list rows shrink text.
extension RowTextTrimming on String {
  /// Cuts to [max] characters preferring to end on a word boundary, adding an
  /// ellipsis only when something was actually removed.
  String trimToWords(int max) {
    if (max <= 0) return '';
    if (length <= max) return this;
    final slice = substring(0, max);
    final lastSpace = slice.lastIndexOf(' ');
    final cut = lastSpace > max ~/ 2 ? slice.substring(0, lastSpace) : slice;
    return '${cut.trimRight()}…';
  }

  /// Collapses newlines and tabs into single spaces, for titles that must stay
  /// on one visual line.
  String get asSingleLine => replaceAll(RegExp(r'\s+'), ' ').trim();
}
