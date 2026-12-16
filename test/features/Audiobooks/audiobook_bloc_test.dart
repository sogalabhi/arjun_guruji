import 'package:arjun_guruji/features/AudioPlayer/domain/queue_rules.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_bloc.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_event.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/sleep_timer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import '../AudioPlayer/fakes.dart';
import 'book_fakes.dart';

void main() {
  late FakeAudioEngine engine;
  late Box box;
  late GlobalAudioPlayerBloc bloc;
  var clock = DateTime(2026, 1, 1, 22);

  GlobalAudioPlayerBloc make() => GlobalAudioPlayerBloc(
        settingsBox: box,
        engine: engine,
        now: () => clock,
        sleepTick: const Duration(hours: 1), // the tests tick by hand
      );

  setUp(() async {
    clock = DateTime(2026, 1, 1, 22);
    engine = FakeAudioEngine();
    box = await openTestBox();
    bloc = make();
  });

  tearDown(() async {
    await bloc.close();
    await box.deleteFromDisk();
  });

  final book = bookQueue();

  Future<void> add(GlobalAudioPlayerEvent e) async {
    bloc.add(e);
    await settle();
  }

  group('playing chapters', () {
    test('a chapter plays from its saved place and shows its known length',
        () async {
      await add(
          PlayAudio(category: book, index: 1, at: const Duration(seconds: 90)));
      expect(engine.loaded?.id, 'ch1');
      expect(engine.loadedAt, const Duration(seconds: 90));
      expect(engine.playing, isTrue);
      expect(bloc.state.isAudiobook, isTrue);
      expect(bloc.state.totalDuration, const Duration(minutes: 10));
    });

    test('LoadAudio opens the chapter paused, even if the engine was playing',
        () async {
      await add(PlayAudio(category: fakeCategory(), index: 0));
      expect(engine.playing, isTrue);
      await add(
          LoadAudio(category: book, index: 2, at: const Duration(seconds: 30)));
      expect(engine.loaded?.id, 'ch2');
      expect(engine.loadedAt, const Duration(seconds: 30));
      expect(engine.playing, isFalse);
      expect(bloc.state.isPlaying, isFalse);
      expect(bloc.state.isLoading, isFalse);
      expect(bloc.state.currentPosition, const Duration(seconds: 30));
    });

    test('LoadAudio of the chapter already loaded only moves the position',
        () async {
      await add(LoadAudio(category: book, index: 0));
      final loads = engine.log.where((l) => l.startsWith('load')).length;
      await add(
          LoadAudio(category: book, index: 0, at: const Duration(seconds: 12)));
      expect(engine.log.where((l) => l.startsWith('load')).length, loads);
      expect(engine.seekedTo, const Duration(seconds: 12));
    });

    test('playing the loaded chapter at a time jumps there (tap a sentence)',
        () async {
      await add(PlayAudio(category: book, index: 0));
      await add(
          PlayAudio(category: book, index: 0, at: const Duration(seconds: 47)));
      expect(engine.seekedTo, const Duration(seconds: 47));
      expect(engine.log.where((l) => l.startsWith('load')).length, 1);
    });

    test('a finished chapter hands over to the next and keeps playing',
        () async {
      await add(PlayAudio(category: book, index: 0));
      engine.complete();
      await settle();
      expect(bloc.state.currentIndex, 1);
      expect(engine.loaded?.id, 'ch1');
      expect(engine.playing, isTrue);
    });

    test('Repeat One and Shuffle are ignored for chapters', () async {
      bloc.add(ToggleLoopMode()); // all
      bloc.add(ToggleLoopMode()); // one
      bloc.add(const SetShuffleMode(true));
      await settle();
      expect(bloc.state.repeatMode, AudioRepeat.one);
      await add(PlayAudio(category: book, index: 0));
      expect(engine.repeatOne, isFalse);
      engine.complete();
      await settle();
      expect(bloc.state.currentIndex, 1); // in order, not random, not replayed
      bloc.add(PlayNextAudio());
      await settle();
      expect(bloc.state.currentIndex, 2);
    });

    test(
        'after the last chapter it stops on it, paused at 0:00, without wrapping',
        () async {
      await add(PlayAudio(category: book, index: 2));
      engine.complete();
      await settle();
      expect(bloc.state.currentIndex, 2);
      expect(bloc.state.isPlaying, isFalse);
      expect(bloc.state.currentPosition, Duration.zero);
      expect(bloc.state.currentCategory, isNotNull);
      bloc.add(PlayNextAudio());
      await settle();
      expect(bloc.state.currentIndex, 2);
    });

    test(
        'Previous in the first chapter restarts it instead of wrapping to the last',
        () async {
      await add(PlayAudio(category: book, index: 0));
      engine.emitPosition(const Duration(seconds: 2));
      await settle();
      await add(PlayPreviousAudio());
      expect(bloc.state.currentIndex, 0);
      expect(engine.seekedTo, Duration.zero);
    });

    test('music is unchanged: Repeat One still loops and Shuffle still applies',
        () async {
      bloc.add(ToggleLoopMode());
      bloc.add(ToggleLoopMode());
      await settle();
      await add(PlayAudio(category: fakeCategory(), index: 0));
      expect(engine.repeatOne, isTrue);
    });
  });

  group('speed', () {
    test('is applied to chapters, remembered, and never applied to music',
        () async {
      await add(PlayAudio(category: book, index: 0));
      expect(engine.speed, 1.0);
      await add(const SetAudiobookSpeed(1.5));
      expect(engine.speed, 1.5);
      expect(bloc.state.audiobookSpeed, 1.5);
      expect(box.get(audiobookSpeedKey), 1.5);

      // Next chapter keeps it.
      engine.complete();
      await settle();
      expect(engine.speed, 1.5);

      // Music plays at normal speed, and the saved audiobook speed is untouched.
      await add(PlayAudio(category: fakeCategory(), index: 0));
      expect(engine.speed, 1.0);
      expect(bloc.state.audiobookSpeed, 1.5);

      // Back to a chapter: 1.5 again.
      await add(PlayAudio(category: book, index: 1));
      expect(engine.speed, 1.5);
    });

    test('changing the speed while music plays leaves the music at 1x',
        () async {
      await add(PlayAudio(category: fakeCategory(), index: 0));
      await add(const SetAudiobookSpeed(2));
      expect(engine.speed, 1.0);
      expect(bloc.state.audiobookSpeed, 2);
    });

    test('a new bloc starts at the remembered speed', () async {
      await add(const SetAudiobookSpeed(0.75));
      final again = make();
      expect(again.state.audiobookSpeed, 0.75);
      await again.close();
    });

    test('a speed that is not on the list becomes 1x', () async {
      await add(const SetAudiobookSpeed(3));
      expect(bloc.state.audiobookSpeed, 1.0);
    });
  });

  group('sleep timer', () {
    test('minutes sets a countdown that fades the volume and then pauses',
        () async {
      await add(PlayAudio(category: book, index: 0));
      await add(const SetSleepTimer(minutes: 5));
      expect(bloc.state.sleep?.remaining(clock), const Duration(minutes: 5));

      clock = clock.add(const Duration(minutes: 4, seconds: 30));
      await add(SleepTicked());
      expect(engine.volume, 1.0);
      expect(engine.playing, isTrue);

      clock = clock.add(const Duration(seconds: 26)); // 4 s left
      await add(SleepTicked());
      expect(engine.volume, closeTo(0.25, 1e-9));
      expect(engine.playing, isTrue);

      clock = clock.add(const Duration(seconds: 4));
      await add(SleepTicked());
      expect(engine.playing, isFalse);
      expect(engine.volume, 1.0, reason: 'volume is back for the next play');
      expect(bloc.state.sleep, isNull);
      expect(bloc.state.isPlaying, isFalse);
    });

    test('cancelling puts the volume back', () async {
      await add(PlayAudio(category: book, index: 0));
      await add(const SetSleepTimer(minutes: 5));
      clock = clock.add(const Duration(minutes: 4, seconds: 56));
      await add(SleepTicked());
      expect(engine.volume, lessThan(1));
      await add(const SetSleepTimer.off());
      expect(engine.volume, 1.0);
      expect(bloc.state.sleep, isNull);
    });

    test(
        'end of chapter lets the chapter finish, then waits on the next one, paused',
        () async {
      await add(PlayAudio(category: book, index: 0));
      await add(const SetSleepTimer(endOfChapter: true));
      expect(bloc.state.sleep?.isEndOfChapter, isTrue);
      await add(SleepTicked()); // no clock for this mode
      expect(engine.playing, isTrue);

      engine.complete();
      await settle();
      expect(bloc.state.sleep, isNull);
      expect(bloc.state.currentIndex, 1);
      expect(engine.loaded?.id, 'ch1');
      expect(engine.playing, isFalse);
      expect(bloc.state.isPlaying, isFalse);
      expect(bloc.state.currentPosition, Duration.zero);
    });

    test('end of chapter on the last chapter stops there', () async {
      await add(PlayAudio(category: book, index: 2));
      await add(const SetSleepTimer(endOfChapter: true));
      engine.complete();
      await settle();
      expect(bloc.state.currentIndex, 2);
      expect(bloc.state.isPlaying, isFalse);
      expect(bloc.state.sleep, isNull);
    });

    test('starting music or closing the player turns the timer off', () async {
      await add(PlayAudio(category: book, index: 0));
      await add(const SetSleepTimer(minutes: 10));
      await add(PlayAudio(category: fakeCategory(), index: 0));
      expect(bloc.state.sleep, isNull);

      await add(PlayAudio(category: book, index: 0));
      await add(const SetSleepTimer(minutes: 10));
      await add(StopAudio());
      expect(bloc.state.sleep, isNull);
    });
  });
}
