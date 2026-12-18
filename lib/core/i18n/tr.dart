import 'strings_data.dart';

/// The two interface languages. Content from Firestore (titles, lyrics, books)
/// is already Kannada and is never translated; only interface text is.
const supportedLanguages = ['en', 'kn'];
const defaultLanguage = 'en';

/// The language to start in. A saved choice always wins; otherwise Kannada when
/// the phone's first language is Kannada, else English.
String pickLanguage(String? saved, List<String> deviceLanguageCodes) {
  if (saved != null && supportedLanguages.contains(saved)) return saved;
  final first = deviceLanguageCodes.isEmpty ? '' : deviceLanguageCodes.first;
  return first.toLowerCase().split(RegExp('[-_]')).first == 'kn' ? 'kn' : defaultLanguage;
}

/// Looks interface text up in the shared table (assets/i18n/strings.json).
///
///   tr('nav.books')                       -> "Books" / "ಪುಸ್ತಕಗಳು"
///   tr('today.until', {'when': '6 PM'})   -> fills {when}
///   tr.plural('events.photoCount', 3)     -> uses ".one" for 1, else ".other"
///
/// A missing Kannada entry falls back to English, a missing key to the key.
class Tr {
  const Tr(this.lang, [this._table = kStrings]);

  /// English, the language of every widget test and the fallback outside a scope.
  static const Tr en = Tr('en');
  static const Tr kn = Tr('kn');

  final String lang;
  final Map<String, Map<String, String>> _table;

  bool get isKannada => lang == 'kn';

  String call(String key, [Map<String, Object?>? params]) {
    final entry = _table[key];
    final raw = _pick(entry) ?? key;
    if (params == null) return raw;
    return raw.replaceAllMapped(RegExp(r'\{(\w+)\}'), (m) {
      final name = m.group(1)!;
      return params.containsKey(name) ? '${params[name]}' : m.group(0)!;
    });
  }

  String? _pick(Map<String, String>? entry) {
    if (entry == null) return null;
    final own = entry[lang];
    if (own != null && own.isNotEmpty) return own;
    return entry['en'];
  }

  String plural(String key, num n, [Map<String, Object?>? params]) =>
      call('$key.${n == 1 ? 'one' : 'other'}', {'n': n, ...?params});

  @override
  bool operator ==(Object other) => other is Tr && other.lang == lang;

  @override
  int get hashCode => lang.hashCode;
}
