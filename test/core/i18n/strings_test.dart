import 'dart:convert';
import 'dart:io';

import 'package:arjun_guruji/core/i18n/strings_data.dart';
import 'package:arjun_guruji/core/i18n/tr.dart';
import 'package:flutter_test/flutter_test.dart';

final _kannada = RegExp(r'[\u0C80-\u0CFF]');
String _placeholders(String text) =>
    (RegExp(r'\{(\w+)\}').allMatches(text).map((m) => m.group(1)!).toList()..sort()).join(',');

/// Kept the same in Kannada on purpose: names and abbreviations.
const _sameInKannada = {
  'lang.name.en', 'books.pdf', 'today.dateIst', 'time.clock', 'settings.sizeOf',
  'reader.placeOf', 'ab.subtitle', 'events.timesIst', 'settings.shareText',
  'donate.upiId', 'reader.ofN',
};
final _noKannadaLetters = RegExp(
    r'^(lang\.setting|ios\.|contact\.(whatsapp|call|directionsTo|openMaps|tapSub)|consent\.text|settings\.usageText|search\.emptyMessage)');

Map<String, dynamic> _json() =>
    jsonDecode(File('assets/i18n/strings.json').readAsStringSync()) as Map<String, dynamic>;

Iterable<File> _dartFiles(String dir) => Directory(dir)
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.freezed.dart') && !f.path.endsWith('strings_data.dart'));

String _withoutComments(String source) => source
    .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
    .split('\n')
    .where((l) => !l.trimLeft().startsWith('//'))
    .join('\n');

void main() {
  group('the shared table (assets/i18n/strings.json, the same file as the website)', () {
    test('the Dart copy equals the JSON (run: dart run tool/gen_strings.dart)', () {
      final json = _json();
      expect(kStrings.keys.toList(), json.keys.toList());
      for (final entry in json.entries) {
        final v = entry.value as Map<String, dynamic>;
        expect(kStrings[entry.key], {'en': v['en'], 'kn': v['kn']}, reason: entry.key);
      }
    });

    test('every key has a non-empty English and Kannada text', () {
      expect(kStrings.length, greaterThan(300));
      kStrings.forEach((key, v) {
        expect(v.keys.toSet(), {'en', 'kn'}, reason: key);
        expect(v['en']!.trim(), isNotEmpty, reason: '$key: English');
        expect(v['kn']!.trim(), isNotEmpty, reason: '$key: Kannada');
      });
    });

    test('Kannada texts are really Kannada and use the same {placeholders}', () {
      kStrings.forEach((key, v) {
        expect(_placeholders(v['kn']!), _placeholders(v['en']!), reason: '$key: placeholders differ');
        if (!_sameInKannada.contains(key) && !_noKannadaLetters.hasMatch(key)) {
          expect(_kannada.hasMatch(v['kn']!), isTrue, reason: '$key: no Kannada letters');
        }
      });
    });

    test('plural keys come as .one and .other pairs', () {
      final stems = kStrings.keys.where((k) => RegExp(r'\.(one|other)$').hasMatch(k)).map((k) => k.replaceFirst(RegExp(r'\.(one|other)$'), '')).toSet();
      for (final stem in stems) {
        expect(kStrings.containsKey('$stem.one'), isTrue, reason: stem);
        expect(kStrings.containsKey('$stem.other'), isTrue, reason: stem);
      }
    });
  });

  group('Tr', () {
    test('fills {placeholders}, picks plurals and falls back', () {
      expect(Tr.en('today.until', {'when': '6:00 PM'}), 'Until 6:00 PM');
      expect(Tr.kn('today.until', {'when': 'ಸಂಜೆ 6:00'}), 'ಸಂಜೆ 6:00 ವರೆಗೆ');
      expect(Tr.en.plural('events.photoCount', 1), '1 photo');
      expect(Tr.en.plural('events.photoCount', 3), '3 photos');
      expect(Tr.kn.plural('events.photoCount', 3), contains('3'));
      expect(Tr.en('no.such.key'), 'no.such.key');
      const partial = Tr('kn', {'a': {'en': 'English only', 'kn': ''}});
      expect(partial('a'), 'English only');
      expect(Tr.en('today.until'), contains('{when}'));
    });

    test('Kannada names the interface as asked', () {
      expect(Tr.kn('nav.events'), 'ಕಾರ್ಯಕ್ರಮಗಳು');
      expect(Tr.kn('nav.books'), 'ಪುಸ್ತಕಗಳು');
      expect(Tr.kn('nav.settings'), 'ಸೆಟ್ಟಿಂಗ್‌ಗಳು');
      expect(Tr.kn('nav.search'), 'ಹುಡುಕಿ');
      expect(Tr.kn('common.today'), 'ಇಂದು');
    });
  });

  group('the source', () {
    final files = [..._dartFiles('lib')];

    test('every key a screen asks for exists in the table', () {
      final missing = <String>[];
      for (final file in files) {
        final text = _withoutComments(file.readAsStringSync());
        for (final m in RegExp(r'''\b(?:tr|t)\s*(\.plural)?\(\s*['"]([\w.]+)['"]''').allMatches(text)) {
          final key = m.group(2)!;
          for (final k in m.group(1) != null ? ['$key.one', '$key.other'] : [key]) {
            if (!kStrings.containsKey(k)) missing.add('${file.path}: $k');
          }
        }
      }
      expect(missing, isEmpty);
    });

    test('keys built in code (settings.theme.<name>, search.src.<id>...) exist', () {
      for (final k in [
        'settings.theme.light', 'settings.theme.sepia', 'settings.theme.dark',
        'search.src.books', 'search.src.astottara', 'search.src.audio', 'search.src.lyrics',
        'search.sec.book', 'search.sec.astottara', 'search.sec.audio', 'search.sec.lyrics',
        'contact.loc.gurunivasa', 'contact.loc.ashrama',
      ]) {
        expect(kStrings.containsKey(k), isTrue, reason: k);
      }
    });

    // Words that stay English on purpose: names, abbreviations, and files whose
    // text is already written in both languages.
    const allowedText = {
      'Arjun Guruji', 'SNSDS Trust', 'Swarna Nrisimha Datta Sai Peethika Seva Trust',
      'Gurunivasa', 'IST', 'WhatsApp', 'YouTube', 'Facebook', 'Instagram', 'Threads', 'Website',
    };
    // Panchang details are written in Kannada and English side by side; the debug
    // and developer text in push_service / firebase is never shown.
    const skipFiles = {
      'lib/features/Panchang/presentation/widgets/panchang_sections.dart',
      'lib/core/notifications/push_service.dart',
      'lib/firebase_options.dart',
      'lib/features/Contact/data/contact_info.dart',
    };

    test('no visible English is left hard-coded in the screens', () {
      // Text('Words'), label: 'Words', title: 'Words', hintText/tooltip/semanticLabel: 'Words'.
      final shown = RegExp(
          r'''(?:\bText\(\s*|\b(?:label|title|hintText|labelText|tooltip|semanticLabel|message|content):\s*(?:const\s+)?(?:Text\(\s*)?)(?:const\s+)?['"]([^'"$\\]*)['"]''');
      final found = <String>[];
      for (final file in files) {
        final path = file.path.replaceAll('\\', '/');
        if (skipFiles.contains(path)) continue;
        if (!(path.contains('/presentation/') || path.startsWith('lib/core/reader/') || path.startsWith('lib/core/widgets/') || path.startsWith('lib/core/links/') || path.startsWith('lib/screens/'))) continue;
        final text = _withoutComments(file.readAsStringSync());
        for (final m in shown.allMatches(text)) {
          final value = m.group(1)!.trim();
          if (value.isEmpty || allowedText.contains(value)) continue;
          if (RegExp(r'[A-Za-z]{3,}').hasMatch(value)) found.add('$path: "$value"');
        }
      }
      expect(found, isEmpty, reason: 'move these into assets/i18n/strings.json');
    });
  });
}
