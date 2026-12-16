import 'package:arjun_guruji/core/search/search.dart';
import 'package:flutter_test/flutter_test.dart';

// A port of the website's test/search.test.js: same titles, inputs and
// expected results.

// Real titles from the Books, Lyrics and Astottara collections.
const _titles = [
  'ಲಘು ಗುರುಚರಿತ್ರೆ',
  'ಅರ್ಜುನಾಮೃತಧಾರೆ',
  'ಅವಧೂತ ಮಹಿಮೆ',
  'ದಿನಕ್ಕೊಂದು ಶ್ಲೋಕ',
  'ಭಕ್ತಿಕುಸುಮಾಂಜಲಿ',
  'ಅರ್ಜುನಂ ಭಜೇ',
  'ರಾಮ ಬಂದ ಶ್ಯಾಮ ಬಂದ',
  'ಗೀತಾನಿಕೇತನ ಆಶ್ರಮದ ಪ್ರಾರ್ಥನೆ',
  'ಜಯದೇವ (ಶೃಂಗೇರಿ ಮಹಾಸನ್ನಿಧಾನಂ)',
  'ಜಯದೇವ (ಶ್ರೀಧರ)',
  'ಗುರುಪಾದುಕಾ ಸ್ತೋತ್ರಂ',
  'ಜ್ಞಾನಪೂರ್ಣ ಜಗನ್ ಜ್ಯೋತಿ',
  'ಮಂಗಳಂ ಗುರು ಶ್ರೀ',
  'ಹನುಮಾನ್ ಚಾಲೀಸಾ',
  'ಹೇ ಸಾಯಿರಾಮ್',
  'ಕದಂಬಗಿರಿಯ',
  'ಲಲಿತ ಸಹಸ್ರನಾಮ',
  'ಮಂಗಳಂ ಓಂಕಾರ ಮಂಗಳಂ',
  'ರಾಮಾ ರಾಮಾ ಎನ್ನಿರೋ',
  'ಶಕ್ತಿಸಹಿತ ಗಣಪತಿಂ',
  '3. ಶ್ರೀಧರ ಅಷ್ಟೋತ್ತರ',
  '6. ಸಾಯಿಬಾಬಾ ಅಷ್ಟೋತ್ತರ',
  'Bhaja gurunatham',
];

List<String> find(String query) => _titles.where((t) => titleMatches(t, query)).toList();

void main() {
  test('Kannada is written out in English letters', () {
    expect(toLatin('ಲಘು ಗುರುಚರಿತ್ರೆ'), 'laghu gurucharitre');
    expect(toLatin('ಅಮೃತ'), 'amRta');
    expect(toLatin('ಅರ್ಜುನಂ ಭಜೇ'), 'arjunam bhaje');
    expect(toLatin('ಮಂಗಳಂ'), 'mangalam');
    expect(toLatin('ಸಂಪೂರ್ಣ'), 'sampuurna');
  });

  test('different spellings of the same sound give the same words', () {
    for (final group in [
      ['sreedhara', 'shridhar', 'sridhara', 'ಶ್ರೀಧರ'],
      ['jnana', 'gnana', 'ಜ್ಞಾನ'],
      ['sai', 'sayi', 'ಸಾಯಿ'],
      ['ganapathi', 'ganapati'],
      ['avadhoota', 'avaduta', 'ಅವಧೂತ'],
      ['dinakkondu', 'dinakondu'],
    ]) {
      final words = group.map((w) => phoneticWords(w).join(' ')).toList();
      for (final other in words.skip(1)) {
        expect(other, words.first, reason: group.join(', '));
      }
    }
  });

  test('English letters find Kannada titles', () {
    expect(find('guru charitre'), ['ಲಘು ಗುರುಚರಿತ್ರೆ']);
    expect(find('gurucharitre'), ['ಲಘು ಗುರುಚರಿತ್ರೆ']);
    expect(find('arjunamrita'), ['ಅರ್ಜುನಾಮೃತಧಾರೆ']);
    expect(find('arjunamrutha'), ['ಅರ್ಜುನಾಮೃತಧಾರೆ']);
    expect(find('dinakondu sloka'), ['ದಿನಕ್ಕೊಂದು ಶ್ಲೋಕ']);
    expect(find('bhakti kusumanjali'), ['ಭಕ್ತಿಕುಸುಮಾಂಜಲಿ']);
    expect(find('shringeri'), ['ಜಯದೇವ (ಶೃಂಗೇರಿ ಮಹಾಸನ್ನಿಧಾನಂ)']);
    expect(find('kadambagiri'), ['ಕದಂಬಗಿರಿಯ']);
    expect(find('hanuman chalisa'), ['ಹನುಮಾನ್ ಚಾಲೀಸಾ']);
    expect(find('omkara'), ['ಮಂಗಳಂ ಓಂಕಾರ ಮಂಗಳಂ']);
    expect(find('jnana'), ['ಜ್ಞಾನಪೂರ್ಣ ಜಗನ್ ಜ್ಯೋತಿ']);
    expect(find('sri dhara'), ['ಜಯದೇವ (ಶ್ರೀಧರ)', '3. ಶ್ರೀಧರ ಅಷ್ಟೋತ್ತರ']);
    expect(find('sai'), ['ಹೇ ಸಾಯಿರಾಮ್', '6. ಸಾಯಿಬಾಬಾ ಅಷ್ಟೋತ್ತರ']);
  });

  test('each typed word may match anywhere, with or without the final a', () {
    expect(find('ram banda'), ['ರಾಮ ಬಂದ ಶ್ಯಾಮ ಬಂದ']);
    expect(find('banda rama'), ['ರಾಮ ಬಂದ ಶ್ಯಾಮ ಬಂದ']);
    expect(find('mangalam'), ['ಮಂಗಳಂ ಗುರು ಶ್ರೀ', 'ಮಂಗಳಂ ಓಂಕಾರ ಮಂಗಳಂ']);
    expect(find('mangalam guru'), ['ಮಂಗಳಂ ಗುರು ಶ್ರೀ']);
  });

  test('Kannada queries work as before and also find titles in English letters', () {
    expect(find('ಗುರು'), ['ಲಘು ಗುರುಚರಿತ್ರೆ', 'ಗುರುಪಾದುಕಾ ಸ್ತೋತ್ರಂ', 'ಮಂಗಳಂ ಗುರು ಶ್ರೀ', 'Bhaja gurunatham']);
    expect(find('Bhaja'), ['ಅರ್ಜುನಂ ಭಜೇ', 'Bhaja gurunatham']);
    expect(titleMatches('anything', '   '), isTrue);
    expect(titleMatches('ಗುರುಪಾದುಕಾ ಸ್ತೋತ್ರಂ', '!!'), isFalse);
  });

  test('whole words rank above words inside other words', () {
    final ranked = searchTitles(_titles, 'rama', (t) => t);
    expect(ranked.take(2).toList(), ['ರಾಮ ಬಂದ ಶ್ಯಾಮ ಬಂದ', 'ರಾಮಾ ರಾಮಾ ಎನ್ನಿರೋ']);
    // ಆಶ್ರಮ: still found, just lower
    expect(ranked, contains('ಗೀತಾನಿಕೇತನ ಆಶ್ರಮದ ಪ್ರಾರ್ಥನೆ'));
    expect(searchScore('ರಾಮ ಬಂದ', 'rama'), greaterThan(searchScore('ಹೇ ಸಾಯಿರಾಮ್', 'rama')));
  });

  test('short queries only match the start of words', () {
    expect(titleMatches('ರಾಮ ಬಂದ', 'ra'), isTrue);
    expect(titleMatches('ಪರಮಹಂಸ', 'ra'), isFalse);
  });

  test('an empty query keeps every item in order', () {
    final items = ['b', 'a'];
    expect(identical(searchTitles(items, '', (t) => t), items), isTrue);
  });

  test('titles become readable English-letter slugs', () {
    expect(toSlug('ಶ್ರೀ ಮಹಾಗಣಪತಿ ಹೋಮ'), 'shri-mahaganapati-homa');
    expect(toSlug('ಅರ್ಜುನಾಮೃತಧಾರೆ'), 'arjunamrutadhare');
    expect(toSlug(' Sai Baba Arti! '), 'sai-baba-arti');
  });

  // Not in the website's tests: the pieces the Dart port could get wrong.
  test('score tiers match the website', () {
    expect(searchScore('anything', ''), 1);
    expect(searchScore('Guru stuti', 'guru'), 100); // raw title starts with it
    expect(searchScore('Sri guru', 'guru'), 90); // raw title contains it
    expect(searchScore('ಗುರು', 'guru'), 4); // whole word 3 + same order 1
  });

  test('ties keep the original order', () {
    final items = ['ಗುರು ಒಂದು', 'ಗುರು ಎರಡು', 'ಗುರು ಮೂರು'];
    expect(searchTitles(items, 'guru', (t) => t), items);
  });
}
