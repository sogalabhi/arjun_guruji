import 'package:arjun_guruji/features/Audiobooks/domain/audiobook.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/audiobook_progress.dart';
import 'package:flutter_test/flutter_test.dart';

import '../AudioPlayer/fakes.dart';

Audiobook book() => Audiobook(
      id: 'gurudaari',
      title: 'ಗುರುದಾರಿ',
      subtitle: '',
      chapters: [
        for (var n = 0; n < 3; n++)
          AudiobookChapter(
              n: n,
              title: 'T$n',
              duration: 100,
              audioFile: 'chap$n.mp3',
              timingFile: 'chap$n.json'),
      ],
    );

void main() {
  group('heard at 97 percent', () {
    test('threshold', () {
      expect(isHeard(96.9, 100), isFalse);
      expect(isHeard(97, 100), isTrue);
      expect(isHeard(100, 100), isTrue);
      expect(isHeard(5, 0), isFalse);
    });

    test('a heard chapter starts again from 0:00, others resume', () {
      final c = book().chapters.first;
      expect(resumeAt(c, 40), 40);
      expect(resumeAt(c, 98), 0);
    });
  });

  group('resume point', () {
    test('no history gives nothing', () {
      expect(BookProgress.empty.resume(book()), isNull);
    });

    test('carries on in the last chapter where it stopped', () {
      final p = BookProgress.empty.saved(1, 42.9);
      final r = p.resume(book())!;
      expect(r.chapter.n, 1);
      expect(r.position, 42);
    });

    test('a finished chapter hands over to the next', () {
      final p = BookProgress.empty.saved(1, 99);
      final r = p.resume(book())!;
      expect(r.chapter.n, 2);
      expect(r.position, 0);
    });

    test('nothing after the finished last chapter', () {
      expect(BookProgress.empty.saved(2, 100).resume(book()), isNull);
    });

    test('an unknown last chapter gives nothing', () {
      expect(BookProgress.empty.saved(9, 10).resume(book()), isNull);
    });
  });

  test('whole-book fraction adds each chapter, capped at its length', () {
    final b = book(); // 300 s
    var p = BookProgress.empty.saved(0, 100).saved(1, 50);
    expect(p.fraction(b), closeTo(0.5, 1e-9));
    p = p.saved(2, 999);
    expect(p.fraction(b), closeTo(250 / 300, 1e-9));
    expect(BookProgress.empty.fraction(b), 0);
  });

  test('chapter ring fraction', () {
    final b = book();
    final p = BookProgress.empty.saved(0, 25);
    expect(p.chapterFraction(b.chapters[0]), 0.25);
    expect(p.chapterFraction(b.chapters[1]), 0);
  });

  group('store', () {
    test('saves per chapter and keeps the last chapter', () {
      final box = MemoryBox();
      final store = AudiobookProgressStore(box);
      store.save('gurudaari', 3, 61.8);
      store.save('gurudaari', 4, 10);
      final p = store.of('gurudaari');
      expect(p.last, 4);
      expect(p.positions, {3: 61, 4: 10});
    });

    test('is remembered by a new store reading the same box', () {
      final box = MemoryBox();
      AudiobookProgressStore(box).save('gurudaari', 7, 33);
      final again = AudiobookProgressStore(box).of('gurudaari');
      expect(again.last, 7);
      expect(again.of(7), 33);
    });

    test('tells listeners when something is saved', () {
      final store = AudiobookProgressStore(MemoryBox());
      var calls = 0;
      store.addListener(() => calls++);
      store.save('gurudaari', 1, 5);
      expect(calls, 1);
    });

    test('unreadable saved data is treated as nothing', () {
      final box = MemoryBox()..data[AudiobookProgressStore.key] = '{not json';
      expect(AudiobookProgressStore(box).of('gurudaari').last, isNull);
    });
  });
}
