import 'kannada_data.dart';

/// Kannada names as on the website (`panchangKannada.js`).
final Map<String, Map<String, String>> _byKind = {
  for (final (kind, en, kn) in kannadaGroups) kind: {for (var i = 0; i < en.length; i++) en[i]: kn[i]},
};

/// All names merged; where a name is in two groups (Jyeshtha as a month and
/// as a Nakshatra) the later group wins, as on the website.
final Map<String, String> kannadaNames = {
  for (final kind in _byKind.values) ...kind,
};

/// [name] in Kannada when [language] is "kn" (by [kind] when given), else
/// unchanged. A name with no translation is returned as it is.
String translateName(String name, {String language = 'kn', String? kind}) {
  if (language != 'kn') return name;
  return _byKind[kind]?[name] ?? kannadaNames[name] ?? name;
}

const List<String> kannadaWeekdays = ['ಭಾನುವಾರ', 'ಸೋಮವಾರ', 'ಮಂಗಳವಾರ', 'ಬುಧವಾರ', 'ಗುರುವಾರ', 'ಶುಕ್ರವಾರ', 'ಶನಿವಾರ'];
const List<String> englishWeekdays = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
const List<String> kannadaMonths = [
  'ಜನವರಿ', 'ಫೆಬ್ರವರಿ', 'ಮಾರ್ಚ್', 'ಏಪ್ರಿಲ್', 'ಮೇ', 'ಜೂನ್', 'ಜುಲೈ', 'ಆಗಸ್ಟ್', 'ಸೆಪ್ಟೆಂಬರ್', 'ಅಕ್ಟೋಬರ್', 'ನವೆಂಬರ್', 'ಡಿಸೆಂಬರ್',
];
const List<String> englishMonths = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December',
];
