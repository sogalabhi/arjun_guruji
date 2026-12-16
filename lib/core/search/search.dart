// Title search that accepts Kannada script or Kannada typed in English letters
// ("sreedhara", "shridhar" and "ಶ್ರೀಧರ" all find ಶ್ರೀಧರ ಅಷ್ಟೋತ್ತರ").
//
// A line-by-line port of the website's src/data/search.js
// (arjun-guruji-web). Pure Dart, no Flutter. Keep the two in step: the tests in
// test/core/search/search_test.dart are the website's test/search.test.js, and
// test/core/web_slugs_test.dart holds values made by the website code.

// Kannada letters to rough English letters. "R" marks vocalic r (ಋ, ೃ), which
// people type as either "ru" or "ri"; _titleWords() expands it both ways.
const _vowels = {
  'ಅ': 'a', 'ಆ': 'aa', 'ಇ': 'i', 'ಈ': 'ii', 'ಉ': 'u', 'ಊ': 'uu', 'ಋ': 'R',
  'ಎ': 'e', 'ಏ': 'e', 'ಐ': 'ai', 'ಒ': 'o', 'ಓ': 'o', 'ಔ': 'au',
};
const _consonants = {
  'ಕ': 'k', 'ಖ': 'kh', 'ಗ': 'g', 'ಘ': 'gh', 'ಙ': 'n',
  'ಚ': 'ch', 'ಛ': 'chh', 'ಜ': 'j', 'ಝ': 'jh', 'ಞ': 'n',
  'ಟ': 't', 'ಠ': 'th', 'ಡ': 'd', 'ಢ': 'dh', 'ಣ': 'n',
  'ತ': 't', 'ಥ': 'th', 'ದ': 'd', 'ಧ': 'dh', 'ನ': 'n',
  'ಪ': 'p', 'ಫ': 'ph', 'ಬ': 'b', 'ಭ': 'bh', 'ಮ': 'm',
  'ಯ': 'y', 'ರ': 'r', 'ಱ': 'r', 'ಲ': 'l', 'ವ': 'v',
  'ಶ': 'sh', 'ಷ': 'sh', 'ಸ': 's', 'ಹ': 'h', 'ಳ': 'l', 'ೞ': 'l',
};
const _vowelSigns = {
  'ಾ': 'aa', 'ಿ': 'i', 'ೀ': 'ii', 'ು': 'u', 'ೂ': 'uu', 'ೃ': 'R',
  'ೆ': 'e', 'ೇ': 'e', 'ೈ': 'ai', 'ೊ': 'o', 'ೋ': 'o', 'ೌ': 'au',
};
const _virama = '್';
const _anusvara = 'ಂ';
const _visarga = 'ಃ';
final _nasalBefore = RegExp(r'^[kgcjtdn]');

/// Kannada script to English letters; other characters pass through lowercased.
String toLatin(String text) {
  final chars = text.runes.map(String.fromCharCode).toList();
  final out = StringBuffer();
  for (var i = 0; i < chars.length; i++) {
    final c = chars[i];
    final next = i + 1 < chars.length ? chars[i + 1] : null;
    final consonant = _consonants[c];
    if (consonant != null) {
      out.write(consonant);
      if (next == _virama) {
        i++;
      } else if (next != null && _vowelSigns[next] != null) {
        out.write(_vowelSigns[chars[++i]]);
      } else {
        out.write('a');
      }
    } else if (_vowels[c] != null) {
      out.write(_vowels[c]);
    } else if (c == _anusvara) {
      // ಮಂಗಳ is "mangala" but ಅರ್ಜುನಂ is "arjunam" and ಸಂಪೂರ್ಣ is "sampuurna".
      out.write(_nasalBefore.hasMatch(_consonants[next] ?? '') ? 'n' : 'm');
    } else if (c == _visarga) {
      out.write('h');
    } else {
      out.write(c.toLowerCase());
    }
  }
  return out.toString();
}

/// One ordered rule: a pattern and what replaces it. [replace] is used when
/// the replacement needs the first captured group ("$1" in the website code).
class _Rule {
  final RegExp pattern;
  final String Function(Match m) replace;
  const _Rule(this.pattern, this.replace);
}

// Spellings that sound alike, reduced to one form. Applied in order, to one
// word of English letters at a time.
final List<_Rule> _rules = [
  _Rule(RegExp('ksh|x'), (_) => 'ks'),
  _Rule(RegExp('jn|gn|gy|dny'), (_) => 'gn'), // ಜ್ಞಾನ: jnana, gnana, gyana
  _Rule(RegExp('sh'), (_) => 's'),
  _Rule(RegExp('ch'), (_) => 'c'),
  _Rule(RegExp('w'), (_) => 'v'),
  _Rule(RegExp('z'), (_) => 'j'),
  _Rule(RegExp('f'), (_) => 'p'),
  _Rule(RegExp('q'), (_) => 'k'),
  _Rule(RegExp('([kgcjtdpb])h'), (m) => m[1]!), // bh, th, dh... ಭ/ಬ and ತ/ಥ are typed either way
  _Rule(RegExp('ee'), (_) => 'i'),
  _Rule(RegExp('ii'), (_) => 'i'),
  _Rule(RegExp('oo'), (_) => 'u'),
  _Rule(RegExp('uu'), (_) => 'u'),
  _Rule(RegExp('aa'), (_) => 'a'),
  _Rule(RegExp('ayi'), (_) => 'ai'), // ಸಾಯಿ: sai, sayi
  _Rule(RegExp('m(?=[kgcjtdn])'), (_) => 'n'), // omkara, onkara
  _Rule(RegExp(r'(.)\1+'), (m) => m[1]!), // datta, data
];

// The last rule is not global: (.)a$ matches at most once anyway.
final _finalA = RegExp(r'(.)a$'); // ರಾಮ is "rama", but people also type "ram"

String _phoneticWord(String word) {
  var w = word;
  for (final rule in _rules) {
    w = w.replaceAllMapped(rule.pattern, rule.replace);
  }
  return w.replaceFirstMapped(_finalA, (m) => m[1]!);
}

final _notLetters = RegExp('[^a-zR]+');

// Digits and punctuation separate words and are otherwise ignored.
List<String> _latinWords(String text) =>
    toLatin(text.toLowerCase()).split(_notLetters).where((w) => w.isNotEmpty).toList();

/// Text (Kannada or English letters) to its phonetic words.
List<String> phoneticWords(String text) =>
    _latinWords(text).map((w) => _phoneticWord(w.replaceAll('R', 'ru'))).toList();

final Map<String, List<List<String>>> _titleCache = {};

// A title's phonetic words, once with ಋ as "ru" and, if it has one, once as "ri".
List<List<String>> _titleWords(String title) {
  var forms = _titleCache[title];
  if (forms == null) {
    final latin = _latinWords(title);
    final readings = latin.any((w) => w.contains('R')) ? ['ru', 'ri'] : ['ru'];
    forms = [
      for (final r in readings) [for (final w in latin) _phoneticWord(w.replaceAll('R', r))],
    ];
    _titleCache[title] = forms;
  }
  return forms;
}

// How well one query word fits a title: 3 for a whole word, 2 for the start of
// a word, 1 for inside the title (so "guru charitre" finds ಗುರುಚರಿತ್ರೆ), 0 for no match.
int _wordScore(String queryWord, List<String> words, String joined) {
  var best = 0;
  for (final w in words) {
    if (w == queryWord) return 3;
    if (w.startsWith(queryWord)) best = 2;
  }
  if (best == 0 && queryWord.length >= 3 && joined.contains(queryWord)) best = 1;
  return best;
}

/// 0 when the title does not match; higher numbers are better matches.
int searchScore(String title, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return 1;
  final raw = title.toLowerCase();
  if (raw.contains(q)) return raw.startsWith(q) ? 100 : 90;

  final queryWords = phoneticWords(q);
  if (queryWords.isEmpty) return 0;
  var best = 0;
  for (final words in _titleWords(title)) {
    final joined = words.join();
    var score = 0;
    for (final qw in queryWords) {
      final s = _wordScore(qw, words, joined);
      if (s == 0) {
        score = 0;
        break;
      }
      score += s;
    }
    if (score > 0 && joined.contains(queryWords.join())) score += 1; // words in the same order
    if (score > best) best = score;
  }
  return best;
}

/// (The website calls this `matches`; renamed here because flutter_test exports a
/// matcher with that name.)
bool titleMatches(String title, String query) => searchScore(title, query) > 0;

/// Readable English-letter form for URLs: ಶ್ರೀ ಮಹಾಗಣಪತಿ ಹೋಮ → "shri-mahaganapati-homa".
String toSlug(String text) => toLatin(text.toLowerCase())
    .replaceAll('R', 'ru')
    .replaceAll('aa', 'a')
    .replaceAll('ii', 'i')
    .replaceAll('uu', 'u')
    .replaceAll(RegExp('[^a-z0-9]+'), '-')
    .replaceAll(RegExp('^-+|-+\$'), '');

/// Items whose title matches, best matches first, otherwise in their original
/// order. A blank query returns [items] itself.
List<T> searchTitles<T>(List<T> items, String query, String Function(T item) getTitle) {
  if (query.trim().isEmpty) return items;
  final scored = <({T item, int index, int score})>[];
  for (var i = 0; i < items.length; i++) {
    final score = searchScore(getTitle(items[i]), query);
    if (score > 0) scored.add((item: items[i], index: i, score: score));
  }
  scored.sort((a, b) => b.score != a.score ? b.score - a.score : a.index - b.index);
  return [for (final r in scored) r.item];
}
