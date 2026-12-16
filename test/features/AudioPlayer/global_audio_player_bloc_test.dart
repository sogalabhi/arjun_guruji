import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/queue_rules.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_bloc.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_event.dart';

import 'fakes.dart';

void main() {
  late FakeAudioEngine engine;
  late Box box;
  late GlobalAudioPlayerBloc bloc;

  setUp(() async {
    engine = FakeAudioEngine();
    box = await openTestBox();
    bloc = makeBloc(engine, box);
  });

  tearDown(() async {
    await bloc.close();
    await box.deleteFromDisk();
  });

  final category = fakeCategory();

  Future<void> start([int index = 0]) async {
    bloc.add(PlayAudio(category: category, index: index));
    await settle();
  }

  test('playing a track loads it, plays it and shows it', () async {
    await start(1);
    expect(engine.loaded?.id, 'a2');
    expect(engine.playing, isTrue);
    expect(bloc.state.currentIndex, 1);
    expect(bloc.state.isPlaying, isTrue);
    expect(bloc.state.isLoading, isFalse);
    expect(bloc.state.hasError, isFalse);
  });

  test('pause and resume', () async {
    await start();
    bloc.add(PauseAudio());
    await settle();
    expect(bloc.state.isPlaying, isFalse);
    bloc.add(ResumeAudio());
    await settle();
    expect(bloc.state.isPlaying, isTrue);
  });

  test('pausing while the track is still loading does not start it afterwards',
      () async {
    engine.loadGate = Completer<void>();
    bloc.add(PlayAudio(category: category, index: 0));
    await settle();
    expect(bloc.state.isLoading, isTrue);
    bloc.add(PauseAudio());
    await settle();
    engine.finishLoad();
    await settle();
    expect(engine.log.contains('play'), isFalse);
    expect(bloc.state.isPlaying, isFalse);
    expect(bloc.state.isLoading, isFalse);
  });

  test('tapping the track that is already playing does nothing', () async {
    await start();
    final loads = engine.log.where((l) => l.startsWith('load')).length;
    await start();
    expect(engine.log.where((l) => l.startsWith('load')).length, loads);
  });

  group('next and previous', () {
    test(
        'Next plays the next track; at the end with Repeat off it stops on the last track at 0:00',
        () async {
      await start(1);
      bloc.add(PlayNextAudio());
      await settle();
      expect(bloc.state.currentIndex, 2);

      engine.emitPosition(const Duration(seconds: 42));
      await settle();
      bloc.add(PlayNextAudio());
      await settle();
      // Still on the last track, paused at 0:00, and the track is kept for the mini player.
      expect(bloc.state.currentCategory, isNotNull);
      expect(bloc.state.currentIndex, 2);
      expect(bloc.state.isPlaying, isFalse);
      expect(bloc.state.currentPosition, Duration.zero);
      expect(engine.playing, isFalse);
      expect(engine.seekedTo, Duration.zero);
    });

    test('Next wraps to the first track with Repeat All', () async {
      bloc.add(ToggleLoopMode());
      await settle();
      expect(bloc.state.repeatMode, AudioRepeat.all);
      await start(2);
      bloc.add(PlayNextAudio());
      await settle();
      expect(bloc.state.currentIndex, 0);
    });

    test('Next with Shuffle never repeats the current track', () async {
      final shuffled = makeBloc(engine, box);
      addTearDown(shuffled.close);
      shuffled.add(const SetShuffleMode(true));
      shuffled.add(PlayAudio(category: category, index: 1));
      await settle();
      for (var i = 0; i < 30; i++) {
        final before = shuffled.state.currentIndex;
        shuffled.add(PlayNextAudio());
        await settle();
        expect(shuffled.state.currentIndex, isNot(before));
      }
    });

    test('Previous restarts after 3 seconds, otherwise goes back and wraps',
        () async {
      await start(1);
      engine.emitPosition(const Duration(seconds: 5));
      await settle();
      bloc.add(PlayPreviousAudio());
      await settle();
      expect(bloc.state.currentIndex, 1);
      expect(bloc.state.currentPosition, Duration.zero);
      expect(engine.seekedTo, Duration.zero);

      bloc.add(PlayPreviousAudio());
      await settle();
      expect(bloc.state.currentIndex, 0);

      bloc.add(PlayPreviousAudio());
      await settle();
      expect(bloc.state.currentIndex, 2); // wrapped
    });

    test('a one-track list: Next with Repeat off stops, Repeat All replays it',
        () async {
      final single = fakeCategory(audios: [fakeTrack(1)], id: 'one');
      bloc.add(PlayAudio(category: single, index: 0));
      await settle();
      bloc.add(PlayNextAudio());
      await settle();
      expect(bloc.state.isPlaying, isFalse);
      expect(bloc.state.currentCategory, isNotNull);

      bloc.add(ToggleLoopMode());
      bloc.add(ResumeAudio());
      await settle();
      bloc.add(PlayNextAudio());
      await settle();
      expect(bloc.state.currentIndex, 0);
      expect(bloc.state.isPlaying, isTrue);
    });
  });

  group('when a track ends', () {
    test(
        'Repeat off plays through the list, then stops on the last track at 0:00 with the mini player kept',
        () async {
      await start(0);
      engine.complete();
      await settle();
      expect(bloc.state.currentIndex, 1);
      expect(bloc.state.isPlaying, isTrue);

      engine.complete();
      await settle();
      expect(bloc.state.currentIndex, 2);

      engine.emitPosition(const Duration(seconds: 90));
      await settle();
      engine.complete();
      await settle();
      expect(bloc.state.currentIndex, 2);
      expect(bloc.state.currentCategory, isNotNull);
      expect(bloc.state.isPlaying, isFalse);
      expect(bloc.state.currentPosition, Duration.zero);
      expect(engine.playing, isFalse);

      // It can be played again from the start.
      bloc.add(ResumeAudio());
      await settle();
      expect(bloc.state.isPlaying, isTrue);
      expect(bloc.state.currentIndex, 2);
    });

    test('Repeat All wraps from the last track to the first', () async {
      bloc.add(ToggleLoopMode());
      await start(2);
      engine.complete();
      await settle();
      expect(bloc.state.currentIndex, 0);
      expect(bloc.state.isPlaying, isTrue);
    });

    test('Repeat One replays the same track', () async {
      bloc.add(ToggleLoopMode());
      bloc.add(ToggleLoopMode());
      await settle();
      expect(bloc.state.repeatMode, AudioRepeat.one);
      expect(engine.repeatOne, isTrue);
      await start(1);
      engine.complete();
      await settle();
      expect(bloc.state.currentIndex, 1);
      expect(engine.seekedTo, Duration.zero);
      expect(engine.playing, isTrue);
    });
  });

  group('seeking', () {
    test('seeks are clamped to the track and Back / Forward move 10 seconds',
        () async {
      await start();
      engine.emitDuration(const Duration(seconds: 100));
      engine.emitPosition(const Duration(seconds: 50));
      await settle();

      bloc.add(const SkipAudio(skipInterval));
      await settle();
      expect(engine.seekedTo, const Duration(seconds: 60));
      expect(bloc.state.currentPosition, const Duration(seconds: 60));

      bloc.add(const SeekAudio(Duration(seconds: 500)));
      await settle();
      expect(engine.seekedTo, const Duration(seconds: 100));

      engine.emitPosition(const Duration(seconds: 4));
      await settle();
      bloc.add(SkipAudio(-skipInterval));
      await settle();
      expect(engine.seekedTo, Duration.zero);
    });
  });

  group('errors', () {
    test(
        'a track that cannot load shows the error; Try again resumes at the same position',
        () async {
      await start();
      engine.emitDuration(const Duration(seconds: 200));
      engine.emitPosition(const Duration(seconds: 73));
      await settle();

      engine.fail();
      await settle();
      expect(bloc.state.hasError, isTrue);
      expect(bloc.state.isPlaying, isFalse);
      expect(bloc.state.isLoading, isFalse);
      expect(bloc.state.currentPosition, const Duration(seconds: 73));

      // Late position updates from the broken player do not move the resume point.
      engine.emitPosition(Duration.zero);
      await settle();
      expect(bloc.state.currentPosition, const Duration(seconds: 73));

      bloc.add(RetryAudio());
      await settle();
      expect(engine.loadedAt, const Duration(seconds: 73));
      expect(bloc.state.hasError, isFalse);
      expect(bloc.state.isPlaying, isTrue);
      expect(engine.playing, isTrue);
    });

    test('a failing load, then a successful retry', () async {
      engine.failLoad = true;
      await start(1);
      expect(bloc.state.hasError, isTrue);
      expect(bloc.state.currentIndex, 1);
      expect(bloc.state.isLoading, isFalse);

      engine.failLoad = false;
      bloc.add(ResumeAudio()); // the Play button says "Try again"
      await settle();
      expect(bloc.state.hasError, isFalse);
      expect(bloc.state.isPlaying, isTrue);
    });

    test('Next after an error plays the next track', () async {
      engine.failLoad = true;
      await start(0);
      engine.failLoad = false;
      bloc.add(PlayNextAudio());
      await settle();
      expect(bloc.state.hasError, isFalse);
      expect(bloc.state.currentIndex, 1);
    });
  });

  test('Close stops playback and clears the track', () async {
    await start();
    bloc.add(StopAudio());
    await settle();
    expect(bloc.state.currentCategory, isNull);
    expect(bloc.state.isPlaying, isFalse);
    expect(engine.log.last, 'stop');
  });

  group('saved settings', () {
    test('shuffle and repeat are saved under the old keys and restored',
        () async {
      bloc.add(ToggleShuffleMode());
      bloc.add(ToggleLoopMode());
      await settle();
      expect(box.get('audio_shuffle_mode'), isTrue);
      expect(
          box.get('audio_loop_mode'), 2); // All, in the old LoopMode numbering

      final again = makeBloc(FakeAudioEngine(), box);
      addTearDown(again.close);
      expect(again.state.isShuffleEnabled, isTrue);
      expect(again.state.repeatMode, AudioRepeat.all);
    });

    test('an old saved loop mode of 1 means Repeat One', () async {
      await box.put('audio_loop_mode', 1);
      final again = makeBloc(FakeAudioEngine(), box);
      addTearDown(again.close);
      expect(again.state.repeatMode, AudioRepeat.one);
    });

    test('Play all turns Shuffle off, Shuffle turns it on', () async {
      bloc.add(const SetShuffleMode(true));
      await settle();
      expect(bloc.state.isShuffleEnabled, isTrue);
      bloc.add(const SetShuffleMode(false));
      await settle();
      expect(bloc.state.isShuffleEnabled, isFalse);
      expect(box.get('audio_shuffle_mode'), isFalse);
    });
  });
}
