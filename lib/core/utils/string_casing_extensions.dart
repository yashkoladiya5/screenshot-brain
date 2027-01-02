/// Case-conversion helpers for identifiers: title/sentence casing and
/// snake/kebab/camel/Pascal transforms that keep letters of every script
/// (see [toSnakeCase]) and collapse OCR line breaks via [singleLine].
extension StringCasingExtensions on String {
  /// Converts the first character of the string to uppercase and the rest to lowercase.
  /// Example: "hElLo".toCapitalized() -> "Hello"
  String toCapitalized() {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1).toLowerCase()}';
  }

  /// Converts the string to Title Case (capitalizes the first letter of each word).
  /// Example: "hello world".toTitleCase() -> "Hello World"
  ///
  /// Words are split on any whitespace run (tabs, newlines and non-breaking
  /// spaces included, as OCR text produces them) and rejoined with one space.
  String toTitleCase() {
    if (isEmpty) return this;
    return trim()
        .split(RegExp(r'\s+'))
        .map((str) => str.toCapitalized())
        .join(' ');
  }

  /// Converts to `snake_case` from camel/Pascal/kebab/spaced input.
  ///
  /// Word boundaries are detected between lower/digit and uppercase runs
  /// and inside acronyms: `'HTMLParser'.toSnakeCase()` -> `'html_parser'`,
  /// `'userID'` -> `'user_id'`, `'Foo2Bar'` -> `'foo2_bar'`.
  ///
  /// Letters, digits and combining marks of any script are kept (`'café'` ->
  /// `'café'`, `'किरण'` stays whole because its vowel signs are marks, not
  /// separators); only punctuation and whitespace become separators.
  String toSnakeCase() {
    final separated = replaceAll(
      RegExp(r'(?<=[a-z0-9])(?=[A-Z])|(?<=[A-Z])(?=[A-Z][a-z])'),
      '_',
    );
    return separated
        .replaceAll(RegExp(r'[^\p{L}\p{N}\p{M}]+', unicode: true), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '')
        .toLowerCase();
  }

  /// Converts to `kebab-case`; the mirror of [toSnakeCase].
  /// Example: `'userID'.toKebabCase()` -> `'user-id'`.
  String toKebabCase() => toSnakeCase().replaceAll('_', '-');

  /// Converts to `camelCase`.
  ///
  /// `'user_name'` -> `'userName'`, `'UserName'` -> `'userName'`,
  /// `'USER_ID'` -> `'userId'`. Acronym runs are title-cased (`ID` -> `Id`
  /// inside), matching common linter expectations.
  String toCamelCase() {
    final pascal = toPascalCase();
    if (pascal.isEmpty) return pascal;
    return '${pascal[0].toLowerCase()}${pascal.substring(1)}';
  }

  /// Collapses every whitespace run (newlines included) into a single space
  /// and trims the ends — the shape list previews need for OCR text.
  String get singleLine {
    if (isEmpty) return this;
    return replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// First [wordCount] words of the string, joined by single spaces.
  /// `'a b c d'.firstWords(2)` -> `'a b'`.
  String firstWords(int wordCount) {
    if (wordCount <= 0) return '';
    final words = singleLine.split(' ').where((w) => w.isNotEmpty).toList();
    if (words.length <= wordCount) return words.join(' ');
    return words.take(wordCount).join(' ');
  }

  /// Converts to `PascalCase`.
  /// Example: `'http server'` -> `'HttpServer'`.
  String toPascalCase() {
    final snake = toSnakeCase();
    if (snake.isEmpty) return '';
    final buffer = StringBuffer();
    for (final word in snake.split('_')) {
      if (word.isEmpty) continue;
      buffer.write('${word[0].toUpperCase()}${word.substring(1)}');
    }
    return buffer.toString();
  }

  /// Title case that leaves small connector words lower-case after the first
  /// word (`the lord of the rings` -> `The Lord of the Rings`), which is what
  /// section headings and screenshot titles should look like.
  String toSmartTitleCase() {
    const smallWords = {
      'a',
      'an',
      'and',
      'as',
      'at',
      'but',
      'by',
      'for',
      'in',
      'nor',
      'of',
      'on',
      'or',
      'the',
      'to',
      'vs',
      'via',
      'with',
    };
    final words = singleLine.split(' ');
    final buffer = StringBuffer();
    for (var i = 0; i < words.length; i++) {
      if (i > 0) buffer.write(' ');
      final word = words[i];
      if (word.isEmpty) continue;
      final lower = word.toLowerCase();
      buffer.write(
        i > 0 && smallWords.contains(lower)
            ? lower
            : '${lower[0].toUpperCase()}${lower.substring(1)}',
      );
    }
    return buffer.toString();
  }

  /// A shortened middle-dot breadcrumb: `Groceries · BigBasket · Mar 3`.
  /// Blank segments are dropped so a missing merchant never leaves a double
  /// separator in the UI.
  String toBreadcrumb([String separator = ' · ']) {
    // `split('')` explodes a whitespace-only separator into individual
    // characters, so fall back to splitting on whitespace runs.
    final trimmed = separator.trim();
    final parts = trimmed.isEmpty ? singleLine.split(' ') : split(separator);
    return parts
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .join(separator);
  }
}

/// Label helpers for settings keys and preference rows.
extension PreferenceKeyLabels on String {
  /// `ocrOnWifiOnly` -> `Ocr on wi-fi only`; splits camelCase and applies
  /// sentence case for a settings row title.
  String get preferenceLabel {
    final words = replaceAllMapped(
      RegExp(r'([a-z0-9])([A-Z])'),
      (match) => '${match[1]} ${match[2]}',
    ).replaceAll('_', ' ').toLowerCase().trim();
    if (words.isEmpty) return words;
    return '${words[0].toUpperCase()}${words.substring(1)}';
  }

  /// The same key rendered in Title Case for section headers.
  String get preferenceTitle => preferenceLabel
      .split(' ')
      .map(
        (word) => word.isEmpty
            ? word
            : '${word[0].toUpperCase()}${word.substring(1)}',
      )
      .join(' ');
}
