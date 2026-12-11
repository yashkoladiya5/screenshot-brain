/// Categorizes OCR text from screenshots into high-level buckets and decides
/// whether a screenshot looks like an expense/payment receipt.
///
/// Matching is deliberately conservative:
/// * text is tokenized on case-insensitive word boundaries, so `order` never
///   matches inside `border` and `bill` never matches inside `billion`;
///   apostrophe residue from OCR (`'otp'`, `amazon's`, `users'`) is stripped
///   from token edges so quoted/possessive keywords still match;
/// * every keyword carries a weight (specific brands/phrases score higher
///   than generic words) and multi-word phrases must match as a consecutive
///   token sequence;
/// * a category only wins when its weighted score clears a confidence
///   threshold, otherwise the text falls back to `Other`;
/// * ties between categories are resolved by an explicit priority order.
class CategorizationService {
  /// Per-category weighted keywords. Single words match whole tokens;
  /// phrases (containing a space) match consecutive tokens in order.
  static const Map<String, Map<String, int>> _weightedKeywords = {
    'Payments': {
      'payment': 4,
      'paid': 3,
      'transaction': 3,
      'debit': 3,
      // Bank alerts use the past participle ("Rs 500 debited from your
      // account"); whole-token matching means the base form alone never
      // saw them, so every debit/credit alert landed in `Other`.
      'debited': 3,
      'credit': 3,
      'credited': 3,
      'bank': 3,
      'account': 2,
      'payment successful': 6,
      'amount': 2,
    },
    'UPI Receipts': {
      'upi': 6,
      'gpay': 5,
      'google pay': 5,
      'phonepe': 5,
      'paytm': 5,
      'bhim': 5,
      'upi ref': 8,
      'trxid': 6,
      'transaction id': 4,
      'paid to': 4,
    },
    'Shopping': {
      'amazon': 6,
      'flipkart': 6,
      'myntra': 6,
      'order': 3,
      'order confirmed': 8,
      'shipped': 5,
      'delivered': 4,
      'invoice': 3,
      'purchase': 3,
      'zomato': 5,
      'swiggy': 5,
      'blinkit': 5,
      'zepto': 5,
    },
    'Travel Tickets': {
      'irctc': 8,
      'boarding pass': 8,
      'pnr': 7,
      'railway': 6,
      'flight': 6,
      'train': 4,
      'ticket': 3,
      'bus': 2,
      'cab': 3,
      'uber': 5,
      'ola': 5,
      'booking': 2,
    },
    'Bills': {
      'bill': 3,
      'electricity': 5,
      'electricity bill': 8,
      'water bill': 6,
      'gas bill': 5,
      'mobile bill': 6,
      'recharge': 5,
      'broadband': 5,
      'credit card bill': 8,
      'insurance': 4,
      'postpaid': 5,
    },
    'Documents': {
      'aadhar': 8,
      'aadhaar': 8,
      'pan card': 8,
      'voter': 5,
      'passport': 8,
      'license': 5,
      'certificate': 6,
      'admit card': 6,
      'marksheet': 7,
      'degree': 4,
      'document': 3,
    },
    'OTP Screenshots': {
      'otp': 8,
      'one time password': 8,
      'verification code': 7,
      'login code': 5,
      'do not share': 4,
      'expires': 2,
    },
    'Addresses': {
      'address': 5,
      'delivery address': 7,
      'shipping address': 7,
      'location': 3,
      'map': 2,
      'pin code': 4,
    },
    'Notes': {
      'note': 3,
      'notes': 3,
      'reminder': 4,
      'todo': 5,
      'task': 3,
      'list': 1,
      'idea': 2,
      'important': 1,
    },
    'Social Media': {
      'instagram': 7,
      'facebook': 7,
      'twitter': 6,
      'linkedin': 7,
      'whatsapp': 7,
      'telegram': 6,
      'snapchat': 7,
      'social media': 5,
      'post': 1,
      'profile': 1,
    },
  };

  /// Tie-break order when two categories score the same: earlier wins.
  static const List<String> _categoryPriority = [
    'OTP Screenshots',
    'UPI Receipts',
    'Travel Tickets',
    'Documents',
    'Bills',
    'Shopping',
    'Payments',
    'Social Media',
    'Addresses',
    'Notes',
  ];

  /// Minimum weighted score a category needs to be reported.
  static const int _confidenceThreshold = 4;

  static const Map<String, int> _expenseCues = {
    'payment': 4,
    'paid': 3,
    'receipt': 4,
    'invoice': 4,
    'upi': 3,
    'transaction': 2,
    'debit': 2,
    // Outgoing-money alerts say "debited", not "debit" (see above). "Credit"
    // alerts are incoming money, so neither "credit" nor "balance" belongs
    // here: with the currency bonus they used to carry a credit/balance
    // screenshot over the threshold and inflate total spend. Genuine credit
    // card spends still match via "payment", "purchase", "bill" and friends.
    'debited': 2,
    'purchase': 3,
    'bill': 3,
    'amount': 2,
    'total': 1,
    'transferred': 3,
    'gpay': 3,
    'phonepe': 3,
    'paytm': 3,
    'bhim': 3,
    'paid to': 3,
  };

  /// Currency symbols/codes accepted on either side of the amount. Kept as a
  /// single shared alternation so symbol-before-amount and amount-after-symbol
  /// can never drift apart (the trailing side previously lost `₨`).
  static const String _currencySymbols =
      r'₹|₨|\$|€|£|\bRs\.?|\bINR|\bUSD|\bEUR|\bGBP';

  /// Currency + digits (either order) is a strong structural expense signal.
  static final RegExp _currencyAmountRe = RegExp(
    '(?:$_currencySymbols)\\s*\\d|\\d[\\d.,]*\\s*(?:$_currencySymbols)',
    caseSensitive: false,
  );

  static const double _expenseThreshold = 4;

  /// Case-insensitive, word-boundary-safe tokenizer.
  /// Tokens keep letters, digits and apostrophes (`don't` -> `don't`).
  /// Apostrophe residue that OCR glues onto word edges is stripped so quoted
  /// or possessive keywords still match (`'otp'` -> `otp`, `amazon's` ->
  /// `amazon`, `users'` -> `users`).
  ///
  /// Compiled once: [tokenize] runs for every keyword of every category on
  /// every screenshot, and a per-call pattern compile dominated that loop.
  static final RegExp _tokenRe = RegExp(r"[\p{L}\p{N}']+", unicode: true);

  /// Splitter for multi-word keywords in [weightedScore].
  static final RegExp _phraseSpaceRe = RegExp(r'\s+');

  static List<String> tokenize(String text) {
    final matches = _tokenRe.allMatches(text.toLowerCase());
    final tokens = <String>[];
    for (final match in matches) {
      final token = _stripEdgeApostrophes(match[0]!);
      if (token.isNotEmpty) tokens.add(token);
    }
    return tokens;
  }

  /// Strips leading/trailing apostrophes and a possessive `'s` tail while
  /// preserving interior apostrophes of contractions (`don't` stays `don't`).
  static String _stripEdgeApostrophes(String token) {
    var t = token;
    while (t.startsWith("'")) {
      t = t.substring(1);
    }
    while (t.endsWith("'")) {
      t = t.substring(0, t.length - 1);
    }
    if (t.endsWith("'s")) {
      t = t.substring(0, t.length - 2);
    }
    return t;
  }

  /// Weighted score of [keywords] against [text].
  ///
  /// Each keyword counts once no matter how many times it appears. Multi-word
  /// phrases must appear as consecutive tokens. Exposed so sibling services
  /// (e.g. expense extraction) can reuse the same matching engine.
  static int weightedScore(String text, Map<String, int> keywords) {
    final tokens = tokenize(text);
    if (tokens.isEmpty) return 0;
    int score = 0;
    for (final entry in keywords.entries) {
      final phrase = entry.key
          .toLowerCase()
          .split(_phraseSpaceRe)
          .where((t) => t.isNotEmpty)
          .toList();
      if (phrase.isEmpty) continue;
      if (_containsPhrase(tokens, phrase)) score += entry.value;
    }
    return score;
  }

  static bool _containsPhrase(List<String> tokens, List<String> phrase) {
    if (phrase.length == 1) return tokens.contains(phrase[0]);
    final first = phrase[0];
    for (var i = 0; i <= tokens.length - phrase.length; i++) {
      if (tokens[i] != first) continue;
      var hit = true;
      for (var j = 1; j < phrase.length; j++) {
        if (tokens[i + j] != phrase[j]) {
          hit = false;
          break;
        }
      }
      if (hit) return true;
    }
    return false;
  }

  /// Highest-scoring category among [table], or [fallback] when nothing
  /// clears [threshold]. Ties resolve via [priority] order (earlier wins);
  /// categories present in [table] but absent from [priority] are still
  /// scored (below all ranked categories, in deterministic alphabetical
  /// order among themselves) instead of being silently ignored.
  static String scoreCategories(
    String text,
    Map<String, Map<String, int>> table,
    List<String> priority, {
    int threshold = _confidenceThreshold,
    String fallback = 'Other',
  }) {
    if (text.trim().isEmpty) return fallback;
    final ranked = priority.where(table.containsKey).toSet();
    final unranked = table.keys.where((c) => !ranked.contains(c)).toList()
      ..sort();
    String? best;
    var bestScore = 0;
    for (final category in [...ranked, ...unranked]) {
      final score = weightedScore(text, table[category]!);
      if (score > bestScore) {
        bestScore = score;
        best = category;
      }
    }
    if (best == null || bestScore < threshold) return fallback;
    return best;
  }

  /// Every category this service can return, in tie-break priority order,
  /// followed by the `Other` fallback. Screens use it to build filter chips
  /// without duplicating the vocabulary.
  static List<String> get knownCategories => [..._categoryPriority, 'Other'];

  /// True when [category] is one this service can produce.
  ///
  /// Comparison is trimmed and case-insensitive: stored rows enriched by
  /// older builds used `'bills'`/`'BILLS'`, which the previous exact match
  /// rejected even though the picker displays those very buckets.
  static bool isKnownCategory(String? category) {
    final value = category?.trim().toLowerCase();
    if (value == null || value.isEmpty) return false;
    if (value == 'other') return true;
    return _categoryPriority.any((c) => c.toLowerCase() == value);
  }

  /// Confidence of [text] for [category] as a 0..1 fraction of the strongest
  /// possible single-keyword score. Returns 0 for unknown categories or
  /// blank text, so callers can rank "how sure" without re-scoring.
  static double confidenceFor(String text, String category) {
    final keywords = _weightedKeywords[category];
    if (keywords == null || text.trim().isEmpty) return 0;
    final maxWeight = keywords.values.fold<int>(0, (a, b) => a > b ? a : b);
    if (maxWeight <= 0) return 0;
    final score = weightedScore(text, keywords);
    return (score / maxWeight).clamp(0.0, 1.0);
  }

  /// Confidence of [text] for the category [categorize] would return.
  ///
  /// `Other` is the fallback rather than a scored match, so it always reports
  /// 0 — a caller showing a "confidence" badge should not claim certainty
  /// about a bucket that means "we could not tell".
  static double confidenceOf(String text) {
    final category = categorize(text);
    if (category == 'Other') return 0;
    return confidenceFor(text, category);
  }

  /// Human-readable confidence band for a 0..1 [confidence] value.
  ///
  /// Bands are deliberately coarse: the keyword scorer is a heuristic, and
  /// showing "73%" implied a precision it does not have.
  static String confidenceLabel(double confidence) {
    if (confidence >= 0.75) return 'High';
    if (confidence >= 0.4) return 'Medium';
    if (confidence > 0) return 'Low';
    return 'Unknown';
  }

  /// Categories whose keyword table matches [text] at all, strongest first.
  ///
  /// Unlike [categorize] this does not apply the confidence threshold, so a
  /// UI can offer "did you mean…" alternatives for a low-confidence result.
  static List<String> matchingCategories(String text) {
    if (text.trim().isEmpty) return const [];
    final scored = <(String, int)>[];
    final ranks = <String, int>{
      for (var i = 0; i < _categoryPriority.length; i++)
        _categoryPriority[i]: i,
    };
    for (final category in _categoryPriority) {
      final score = weightedScore(text, _weightedKeywords[category]!);
      if (score > 0) scored.add((category, score));
    }
    scored.sort((a, b) {
      final byScore = b.$2.compareTo(a.$2);
      if (byScore != 0) return byScore;
      return (ranks[a.$1] ?? ranks.length).compareTo(
        ranks[b.$1] ?? ranks.length,
      );
    });
    return [for (final entry in scored) entry.$1];
  }

  /// Categorizes OCR [text] into one of the known categories or `Other`.
  static String categorize(String text) {
    return scoreCategories(
      text,
      _weightedKeywords,
      _categoryPriority,
      threshold: _confidenceThreshold,
    );
  }

  /// True when [text] looks like a payment/expense receipt: a payment-flavoured
  /// vocabulary score (with a bonus for a currency-tagged amount) must clear
  /// the confidence threshold.
  static bool isExpense(String text) {
    if (text.trim().isEmpty) return false;
    var score = weightedScore(text, _expenseCues).toDouble();
    if (_currencyAmountRe.hasMatch(text)) score += 3;
    return score >= _expenseThreshold;
  }

  /// The second-best category for [text], or null when no other category
  /// scores at all. Lets the detail screen offer "Not X? Move to Y".
  static String? runnerUpCategory(String text) {
    final matches = matchingCategories(text);
    final primary = categorize(text);
    for (final candidate in matches) {
      if (candidate != primary) return candidate;
    }
    return null;
  }

  /// A short badge line for a categorization result: `Payments · High`,
  /// or `Other` when the text could not be classified.
  static String categoryBadge(String text) {
    final category = categorize(text);
    if (category == 'Other') return 'Other';
    final band = confidenceLabel(confidenceFor(text, category));
    return '$category · $band';
  }

  /// Categories a user is most likely to pick, ordered by how often they
  /// appear in the canonical list, for the manual re-categorise menu. Keeps
  /// `Other` last so it is never the accidental first tap.
  static List<String> get pickerOrder => [
    for (final category in knownCategories)
      if (category != 'Other') category,
    'Other',
  ];
}

/// Helpers for category pickers built from [CategorizationService].
extension CategoryVocabulary on List<String> {
  /// The vocabulary with `Other` moved to the end so it is never the first
  /// item an accidental tap selects.
  List<String> get withFallbackLast {
    final others = where((category) => category != 'Other').toList();
    if (contains('Other')) others.add('Other');
    return others;
  }

  /// True when [category] belongs to this vocabulary.
  ///
  /// Trimmed and case-insensitive so a chip built from OCR casing still
  /// counts as part of the canonical picker vocabulary.
  bool includesCategory(String category) {
    final needle = category.trim().toLowerCase();
    if (needle.isEmpty) return false;
    return any((value) => value.trim().toLowerCase() == needle);
  }
}

/// Confidence-band colour hints, decoupled from the theme so callers can map
/// a band to their own semantic colour.
enum ConfidenceTone { high, medium, low, unknown }

/// Maps a 0..1 confidence to a coarse tone, matching
/// [CategorizationService.confidenceLabel]'s bands.
ConfidenceTone confidenceToneOf(double confidence) {
  if (confidence >= 0.75) return ConfidenceTone.high;
  if (confidence >= 0.4) return ConfidenceTone.medium;
  if (confidence > 0) return ConfidenceTone.low;
  return ConfidenceTone.unknown;
}
