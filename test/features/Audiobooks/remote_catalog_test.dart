import 'dart:convert';

import 'package:arjun_guruji/features/Audiobooks/data/audiobook_catalog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _index = jsonEncode({
  'books': [
    {
      'id': 'gurudaari',
      'title': 'ಗುರುದಾರಿ',
      'subtitle': 'ಶ್ರೀ ಅರ್ಜುನ ಗುರೂಜಿಯವರ ಚರಿತ್ರೆ',
      'cover': 'https://example.org/gurudaari.jpg',
      'writtenBook': 'ಗುರುದಾರಿ',
      'bookChapterOffset': 1,
      'lastBookChapter': 37,
      'chapters': [
        {'chapter': 0, 'title': 'ಪೀಠಿಕೆ', 'audio': 'chap0.mp3', 'timestamps': 'chap0.json', 'duration': 307.5},
      ],
    },
    {
      'id': 'laghugurucharitre',
      'title': 'ಲಘು ಗುರುಚರಿತ್ರೆ',
      'subtitle': '',
      'cover': 'https://example.org/laghu.jpg',
      'writtenBook': 'ಲಘು ಗುರುಚರಿತ್ರೆ',
      'bookChapterOffset': 0,
      'chapters': [
        {'chapter': 1, 'title': 'ಒಂದು', 'audio': 'chap1.mp3', 'timestamps': 'chap1.json', 'duration': 60},
        {'chapter': 2, 'title': 'ಎರಡು', 'audio': 'https://cdn.example.org/two.mp3', 'timestamps': 'chap2.json', 'duration': 90},
      ],
    },
  ],
});

final _timing = jsonEncode({
  'segments': [
    {'start': 0.0, 'end': 2.0, 'role': 'N', 'text': 'ಒಂದು ವಾಕ್ಯ.'},
  ],
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('reads every book from the website list and keeps a copy', () async {
    final asked = <Uri>[];
    final catalog = AudiobookCatalog(fetch: (url) async {
      asked.add(url);
      return _index;
    });
    final books = await catalog.books();
    expect(books.map((b) => b.id), ['gurudaari', 'laghugurucharitre']);
    expect(asked.single, audiobookIndexUrl);
    final laghu = books[1];
    expect(laghu.coverAsset, isNull);
    expect(laghu.coverUrl, 'https://example.org/laghu.jpg');
    expect(books[0].coverAsset, isNotNull, reason: 'Gurudaari keeps its bundled cover');
    expect(laghu.queue.audios[0].audioUrl,
        'https://firebasestorage.googleapis.com/v0/b/arjun-guruji-app.appspot.com/o/Audiobooks%2Flaghugurucharitre%2Fchap1.mp3?alt=media');
    expect(laghu.queue.audios[1].audioUrl, 'https://cdn.example.org/two.mp3');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(AudiobookCatalog.indexKey), _index);
  });

  test('offline: uses the saved list, then the bundled Gurudaari', () async {
    SharedPreferences.setMockInitialValues({AudiobookCatalog.indexKey: _index});
    final saved = AudiobookCatalog(fetch: (_) async => throw Exception('offline'));
    expect((await saved.books()).length, 2);

    SharedPreferences.setMockInitialValues({});
    final none = AudiobookCatalog(fetch: (_) async => throw Exception('offline'));
    final books = await none.books();
    expect(books.single.id, 'gurudaari');
    expect(books.single.chapters.length, 38);
  });

  test('a new book gets its timing files from the website, then from the saved copy', () async {
    var online = true;
    final asked = <Uri>[];
    final catalog = AudiobookCatalog(fetch: (url) async {
      asked.add(url);
      if (!online) throw Exception('offline');
      return url.path.endsWith('index.json') ? _index : _timing;
    });
    final text = await catalog.chapterText('laghugurucharitre', 1);
    expect(text!.segments.single.text, 'ಒಂದು ವಾಕ್ಯ.');
    expect(asked.last.toString(), 'https://arjunguruji.vercel.app/audiobooks/laghugurucharitre/chap1.json');

    online = false;
    final again = AudiobookCatalog(fetch: (url) async => url.path.endsWith('index.json') ? _index : throw Exception('offline'));
    expect((await again.chapterText('laghugurucharitre', 1))!.segments, isNotEmpty);
  });

  test('Gurudaari timings come from the app, with no download', () async {
    final asked = <Uri>[];
    final catalog = AudiobookCatalog(fetch: (url) async {
      asked.add(url);
      return _index;
    });
    expect((await catalog.chapterText('gurudaari', 0))!.segments, isNotEmpty);
    expect(asked, [audiobookIndexUrl]);
  });

  test('written-book links follow each book\'s chapter numbering', () async {
    final catalog = AudiobookCatalog(fetch: (_) async => _index);
    // Before the list loads, only Gurudaari is known.
    expect(catalog.forWrittenBook(title: 'ಲಘು ಗುರುಚರಿತ್ರೆ'), isNull);
    expect(catalog.forWrittenBook(title: 'ಗುರುದಾರಿ')!.id, 'gurudaari');
    await catalog.books();
    final laghu = catalog.forWrittenBook(title: 'ಲಘು ಗುರುಚರಿತ್ರೆ')!;
    expect(laghu.id, 'laghugurucharitre');
    expect(laghu.bookChapterFor(1), 1);
    expect(laghu.audioChapterFor(5), 5);
    final gurudaari = catalog.forWrittenBook(title: 'ಗುರುದಾರಿ')!;
    expect(gurudaari.bookChapterFor(0), 1);
    expect(gurudaari.bookChapterFor(37), isNull);
    expect(catalog.forWrittenBook(title: 'ಭಕ್ತಿ ಕುಸುಮಾಂಜಲಿ'), isNull);
  });
}
