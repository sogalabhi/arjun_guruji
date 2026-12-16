import 'package:arjun_guruji/features/Audiobooks/data/audiobook_catalog.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/audiobook.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/segments.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the bundled index lists all 38 chapters with lengths and files',
      () async {
    final books = await AudiobookCatalog().books();
    expect(books.length, 1);
    final book = books.single;
    expect(book.id, 'gurudaari');
    expect(book.chapters.length, 38);
    expect(book.chapters.first.n, 0);
    expect(book.chapters.first.audioFile, 'chap0.mp3');
    expect(book.chapters.last.n, 37);
    expect(book.chapters.last.audioFile, 'chaplast.mp3');
    expect(lengthLabel(book.totalLength), '3 h 30 min');
    expect(lengthLabel(book.totalLength), matches(RegExp(r'^\d+ h \d+ min$')));
  });

  test(
      'the player queue has one chapter track per chapter, with the Storage address',
      () async {
    final book = (await AudiobookCatalog().books()).single;
    final q = book.queue;
    expect(q.isAudiobook, isTrue);
    expect(q.audios.length, 38);
    final t = q.audios[3];
    expect(t.id, 'ch3');
    expect(t.isAudiobook, isTrue);
    expect(t.chapter, 3);
    expect(t.audioUrl,
        'https://firebasestorage.googleapis.com/v0/b/arjun-guruji-app.appspot.com/o/Audiobooks%2Fgurudaari%2Fchap3.mp3?alt=media');
    expect(t.knownDuration, book.chapters[3].length);
  });

  test(
      'every chapter has a timing file whose last sentence ends inside the chapter',
      () async {
    final catalog = AudiobookCatalog();
    final book = (await catalog.books()).single;
    for (final c in book.chapters) {
      final text = await catalog.chapterText('gurudaari', c.n);
      expect(text, isNotNull, reason: 'chapter ${c.n}');
      expect(text!.segments, isNotEmpty);
      expect(text.segments.last.end, lessThanOrEqualTo(c.duration + 1.0),
          reason: 'chapter ${c.n}');
      expect(buildBlocks(text.segments), isNotEmpty);
    }
    expect(await catalog.chapterText('gurudaari', 99), isNull);
  });

  test(
      'audio chapter n is book chapter n + 1; the last audio chapter is audio only',
      () {
    expect(bookChapterFor(0), 1);
    expect(bookChapterFor(36), 37);
    expect(bookChapterFor(37), isNull);
    expect(audioChapterFor(1), 0);
  });

  test('the Gurudaari book is recognised by title or cover', () {
    expect(isGurudaariBook(title: 'ಗುರುದಾರಿ'), isTrue);
    expect(isGurudaariBook(title: 'Gurudaari'), isTrue);
    expect(
        isGurudaariBook(
            title: 'x',
            imageUrl: 'https://a/Books%2Fimages%2Fbookgurudaari.jpg'),
        isTrue);
    expect(isGurudaariBook(title: 'ಭಕ್ತಿ ಕುಸುಮಾಂಜಲಿ'), isFalse);
  });

  test('lengthLabel', () {
    expect(lengthLabel(const Duration(minutes: 35)), '35 min');
    expect(lengthLabel(const Duration(minutes: 262)), '4 h 22 min');
  });
}
