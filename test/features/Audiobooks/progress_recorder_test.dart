import 'package:arjun_guruji/features/AudioPlayer/domain/entity/category.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_state.dart';
import 'package:arjun_guruji/features/Audiobooks/data/audiobook_progress_recorder.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/audiobook_progress.dart';
import 'package:flutter_test/flutter_test.dart';

import '../AudioPlayer/fakes.dart';
import 'book_fakes.dart';

void main() {
  late AudiobookProgressStore store;
  late AudiobookProgressRecorder recorder;
  late CategoryEntity book;
  var clock = DateTime(2026, 1, 1, 10);

  setUp(() {
    clock = DateTime(2026, 1, 1, 10);
    store = AudiobookProgressStore(MemoryBox());
    recorder = AudiobookProgressRecorder(store, now: () => clock);
    book = bookQueue(); // chapters of 600 s
  });

  GlobalAudioPlayerState at(int index, double seconds,
          {bool playing = true, bool loading = false, CategoryEntity? cat}) =>
      GlobalAudioPlayerState(
        currentCategory: cat ?? book,
        currentIndex: index,
        isPlaying: playing,
        isLoading: loading,
        currentPosition: Duration(milliseconds: (seconds * 1000).round()),
      );

  void tick(int seconds) => clock = clock.add(Duration(seconds: seconds));

  test(
      'the resume position shown while loading never overwrites the saved place',
      () {
    store.save('gurudaari', 0, 200);
    recorder.onState(
        at(0, 200, playing: false)); // loaded paused at the saved place
    recorder.onState(at(0, 0, playing: true, loading: true));
    expect(store.of('gurudaari').of(0), 200);
  });

  test('saves every five seconds while playing, and at once when paused', () {
    recorder.onState(at(0, 1));
    expect(store.of('gurudaari').of(0), 1, reason: 'first save');
    tick(2);
    recorder.onState(at(0, 3));
    expect(store.of('gurudaari').of(0), 1, reason: 'too soon');
    tick(4);
    recorder.onState(at(0, 7));
    expect(store.of('gurudaari').of(0), 7);
    recorder.onState(at(0, 9, playing: false));
    expect(store.of('gurudaari').of(0), 9, reason: 'a pause saves at once');
    expect(store.of('gurudaari').last, 0);
  });

  test('moving to another chapter closes off the one before', () {
    recorder.onState(at(0, 100));
    tick(1);
    recorder.onState(at(0, 103));
    recorder.onState(at(1, 0, loading: true));
    expect(store.of('gurudaari').of(0), 103);
  });

  test('a chapter that plays to its end is saved as finished', () {
    recorder.onState(at(0, 590));
    tick(10);
    recorder.onState(at(0, 599));
    recorder.onState(at(1, 0, loading: true)); // hands over to the next chapter
    final p = store.of('gurudaari');
    expect(isHeard(p.of(0), 600), isTrue);
  });

  test(
      'the last chapter ending (rewound to 0:00) counts as finished, not as the start',
      () {
    final last = bookQueue(chapters: 1);
    recorder.onState(at(0, 596, cat: last));
    tick(10);
    recorder.onState(at(0, 599, cat: last));
    recorder.onState(at(0, 0, playing: false, cat: last));
    expect(isHeard(store.of('gurudaari').of(0), 600), isTrue);
  });

  test('closing the player (or the app going away) saves the place', () {
    recorder.onState(at(0, 100));
    tick(1);
    recorder.onState(at(0, 140));
    recorder.flush();
    expect(store.of('gurudaari').of(0), 140);

    recorder.onState(const GlobalAudioPlayerState()); // player closed
    expect(store.of('gurudaari').of(0), 140);
  });

  test('music never touches audiobook progress', () {
    recorder.onState(at(0, 30, cat: fakeCategory()));
    expect(store.of('gurudaari').last, isNull);
  });
}
