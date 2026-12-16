import 'dart:async';
import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive/hive.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/entity/category.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/queue_rules.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/sleep_timer.dart';
import 'audio_engine.dart';
import 'global_audio_player_event.dart';
import 'global_audio_player_state.dart';

/// Settings-box keys. Shuffle and repeat are remembered between launches.
const String audioLoopModeKey = 'audio_loop_mode';
const String audioShuffleModeKey = 'audio_shuffle_mode';

/// The audiobook speed, remembered for audiobooks only.
const String audiobookSpeedKey = 'audiobook_speed';

// Internal events for stream updates.
class _PositionUpdated extends GlobalAudioPlayerEvent {
  final Duration position;
  const _PositionUpdated(this.position);

  @override
  List<Object?> get props => [position];
}

class _DurationUpdated extends GlobalAudioPlayerEvent {
  final Duration duration;
  const _DurationUpdated(this.duration);

  @override
  List<Object?> get props => [duration];
}

class _EngineStateUpdated extends GlobalAudioPlayerEvent {
  final EngineState engineState;
  const _EngineStateUpdated(this.engineState);
}

class _EngineFailed extends GlobalAudioPlayerEvent {
  final Object error;
  const _EngineFailed(this.error);
}

/// The queue rules (see `queue_rules.dart`) wired to an [AudioEngine].
/// The queue is the current category's tracks.
class GlobalAudioPlayerBloc
    extends Bloc<GlobalAudioPlayerEvent, GlobalAudioPlayerState> {
  final AudioEngine _engine;
  final Box _settingsBox;
  final Random _random;
  final DateTime Function() _now;
  final Duration _sleepTick;
  Timer? _sleepTimer;

  final List<StreamSubscription> _subs = [];

  // Raw engine facts, combined into the state by [_sync].
  bool _enginePlaying = false;
  bool _engineBuffering = false;
  bool _sourceLoading = false;
  // Whether the listener wants sound: true from a play tap until they pause.
  bool _wantPlay = false;
  bool _ended = false;
  // Bumped for every load and stop, so a slow load that was replaced is ignored.
  int _loadToken = 0;

  GlobalAudioPlayerBloc({
    required Box settingsBox,
    AudioEngine? engine,
    Random? random,
    DateTime Function()? now,
    Duration sleepTick = const Duration(milliseconds: 250),
  })  : _settingsBox = settingsBox,
        _engine = engine ?? JustAudioEngine(),
        _random = random ?? Random(),
        _now = now ?? DateTime.now,
        _sleepTick = sleepTick,
        super(_savedState(settingsBox)) {
    on<PlayAudio>(_onPlayAudio);
    on<LoadAudio>(_onLoadAudio);
    on<SetAudiobookSpeed>(_onSetAudiobookSpeed);
    on<SetSleepTimer>(_onSetSleepTimer);
    on<SleepTicked>(_onSleepTicked);
    on<PauseAudio>(_onPauseAudio);
    on<ResumeAudio>(_onResumeAudio);
    on<RetryAudio>((event, emit) => _retry(emit));
    on<StopAudio>(_onStopAudio);
    on<SeekAudio>((event, emit) => _seekTo(event.position, emit));
    on<SkipAudio>(
        (event, emit) => _seekTo(state.currentPosition + event.offset, emit));
    on<PlayNextAudio>(_onPlayNextAudio);
    on<PlayPreviousAudio>(_onPlayPreviousAudio);
    on<ToggleLoopMode>(_onToggleLoopMode);
    on<ToggleShuffleMode>(
        (event, emit) => _setShuffle(!state.isShuffleEnabled, emit));
    on<SetShuffleMode>((event, emit) => _setShuffle(event.enabled, emit));
    on<SetPlayerPageOpen>(
        (event, emit) => emit(state.copyWith(isPlayerPageOpen: event.isOpen)));

    on<_PositionUpdated>(_onPositionUpdated);
    on<_DurationUpdated>((event, emit) {
      if (!_sourceLoading) emit(state.copyWith(totalDuration: event.duration));
    });
    on<_EngineStateUpdated>(_onEngineStateUpdated);
    on<_EngineFailed>(_onEngineFailed);

    _engine.setRepeatOne(state.repeatMode == AudioRepeat.one);
    _subs.add(_engine.positionStream.listen((p) {
      if (!isClosed) add(_PositionUpdated(p));
    }));
    _subs.add(_engine.durationStream.listen((d) {
      if (!isClosed && d != null) add(_DurationUpdated(d));
    }));
    _subs.add(_engine.stateStream.listen((s) {
      if (!isClosed) add(_EngineStateUpdated(s));
    }));
    _subs.add(_engine.errorStream.listen((e) {
      if (!isClosed) add(_EngineFailed(e));
    }));
  }

  static GlobalAudioPlayerState _savedState(Box box) => GlobalAudioPlayerState(
        repeatMode:
            repeatFromStored(box.get(audioLoopModeKey, defaultValue: 0)),
        isShuffleEnabled:
            box.get(audioShuffleModeKey, defaultValue: false) == true,
        audiobookSpeed: _savedSpeed(box.get(audiobookSpeedKey)),
      );

  static double _savedSpeed(Object? stored) {
    final v = stored is num ? stored.toDouble() : 1.0;
    return audiobookSpeeds.contains(v) ? v : 1.0;
  }

  // --- Playing a track ----------------------------------------------------

  Future<void> _onPlayAudio(
      PlayAudio event, Emitter<GlobalAudioPlayerState> emit) async {
    final already = state.isCurrent(event.category, event.index);
    if (already && !event.fresh) {
      // Audiobooks jump to a place (a tapped sentence) and carry on from there.
      if (event.at != null) await _seekTo(event.at!, emit);
      if (state.hasError) return _retry(emit);
      if (!state.isPlaying) await _resume(emit);
      return;
    }
    await _startTrack(event.category, event.index, emit, resumeAt: event.at);
  }

  Future<void> _onLoadAudio(
      LoadAudio event, Emitter<GlobalAudioPlayerState> emit) async {
    if (state.isCurrent(event.category, event.index) && !state.hasError) {
      if (event.at != null) await _seekTo(event.at!, emit);
      return;
    }
    await _startTrack(event.category, event.index, emit,
        resumeAt: event.at, play: false);
  }

  /// Loads and plays track [index]. [resumeAt] continues from that position.
  /// With [play] false the track is only loaded, paused.
  Future<void> _startTrack(
    CategoryEntity category,
    int index,
    Emitter<GlobalAudioPlayerState> emit, {
    Duration? resumeAt,
    bool play = true,
  }) async {
    if (index < 0 || index >= category.audios.length) return;
    final audio = category.audios[index];
    final token = ++_loadToken;
    _ended = false;
    _sourceLoading = true;
    _wantPlay = play;
    // The sleep timer belongs to audiobooks.
    if (!audio.isAudiobook && state.sleep != null) _setSleep(null, emit);
    emit(state.copyWith(
      currentCategory: category,
      currentIndex: index,
      isLoading: play,
      isPlaying: play,
      hasError: false,
      currentPosition: resumeAt ?? Duration.zero,
      totalDuration: audio.knownDuration ?? Duration.zero,
    ));

    try {
      // A loaded source starts by itself when the engine is still set to play.
      if (!play) await _engine.pause();
      // Audiobooks never loop and use their own speed; music is at 1x.
      await _engine.setRepeatOne(
          !audio.isAudiobook && state.repeatMode == AudioRepeat.one);
      await _engine.setSpeed(audio.isAudiobook ? state.audiobookSpeed : 1.0);
      await _engine.load(audio, initialPosition: resumeAt);
      if (token != _loadToken || isClosed) return;
      _sourceLoading = false;
      // Show the wanted state now; the engine's own events confirm it.
      emit(state.copyWith(isLoading: false, isPlaying: _wantPlay));
      if (_wantPlay) _engine.play();
    } catch (_) {
      if (token != _loadToken || isClosed) {
        return; // replaced by a newer track or stopped
      }
      _sourceLoading = false;
      _fail(emit);
    }
  }

  /// Shows the error state, keeping the position so Try again resumes there.
  void _fail(Emitter<GlobalAudioPlayerState> emit) {
    _wantPlay = false;
    _sourceLoading = false;
    emit(state.copyWith(hasError: true, isLoading: false, isPlaying: false));
  }

  Future<void> _retry(Emitter<GlobalAudioPlayerState> emit) async {
    final category = state.currentCategory;
    if (category == null) return;
    await _startTrack(category, state.currentIndex, emit,
        resumeAt: state.currentPosition);
  }

  // --- Basic controls -----------------------------------------------------

  Future<void> _onPauseAudio(
      PauseAudio event, Emitter<GlobalAudioPlayerState> emit) async {
    _wantPlay = false;
    if (_sourceLoading) emit(state.copyWith(isPlaying: false));
    await _engine.pause();
  }

  Future<void> _onResumeAudio(
      ResumeAudio event, Emitter<GlobalAudioPlayerState> emit) async {
    if (state.currentCategory == null) return;
    if (state.hasError) return _retry(emit);
    await _resume(emit);
  }

  Future<void> _resume(Emitter<GlobalAudioPlayerState> emit) async {
    _wantPlay = true;
    if (_sourceLoading) {
      emit(state.copyWith(isPlaying: true)); // plays as soon as it has loaded
      return;
    }
    if (_ended) {
      _ended = false;
      await _engine.seek(Duration.zero);
    }
    _engine.play();
  }

  Future<void> _onStopAudio(
      StopAudio event, Emitter<GlobalAudioPlayerState> emit) async {
    _loadToken++;
    _sourceLoading = false;
    _wantPlay = false;
    _ended = false;
    _cancelSleepTimer();
    emit(state.copyWith(
      currentPosition: Duration.zero,
      totalDuration: Duration.zero,
      isPlaying: false,
      isLoading: false,
      hasError: false,
      // Clears the track so the mini player hides. copyWith ignores a plain null.
      clearCurrentCategory: true,
      clearSleep: true,
    ));
    await _engine.stop();
    await _engine.setVolume(1);
  }

  Future<void> _seekTo(
      Duration position, Emitter<GlobalAudioPlayerState> emit) async {
    if (state.currentCategory == null) return;
    final target = clampSeek(position, state.totalDuration);
    emit(state.copyWith(currentPosition: target));
    // After an error (or while loading) there is no source to seek: the new
    // position is where Try again will resume.
    if (state.hasError || _sourceLoading) return;
    await _engine.seek(target);
  }

  // --- Next and previous --------------------------------------------------

  Future<void> _onPlayNextAudio(
      PlayNextAudio event, Emitter<GlobalAudioPlayerState> emit) async {
    final category = state.currentCategory;
    if (category == null || category.audios.isEmpty) return;
    // Audiobook chapters always go in order and stop after the last one.
    final book = state.isAudiobook;
    final target = nextIndex(
      index: state.currentIndex,
      length: category.audios.length,
      shuffle: !book && state.isShuffleEnabled,
      repeat: book ? AudioRepeat.off : state.repeatMode,
      random: _random.nextDouble(),
    );
    if (target == null) {
      if (!book) await _stopAtEnd(emit);
    } else {
      await _startTrack(category, target, emit);
    }
  }

  Future<void> _onPlayPreviousAudio(
      PlayPreviousAudio event, Emitter<GlobalAudioPlayerState> emit) async {
    final category = state.currentCategory;
    if (category == null || category.audios.isEmpty) return;
    final book = state.isAudiobook;
    var action = previousAction(
      position: state.currentPosition,
      index: state.currentIndex,
      length: category.audios.length,
      shuffle: !book && state.isShuffleEnabled,
      random: _random.nextDouble(),
    );
    // Audiobooks do not wrap from the first chapter to the last.
    if (book && state.currentIndex <= 0) action = const PreviousAction.restart();
    if (action.restart) {
      await _seekTo(Duration.zero, emit);
    } else {
      await _startTrack(category, action.index!, emit);
    }
  }

  /// End of the list with Repeat off: stay on the last track, paused at 0:00,
  /// so the mini player stays and the track can be played again.
  Future<void> _stopAtEnd(Emitter<GlobalAudioPlayerState> emit) async {
    _wantPlay = false;
    _sourceLoading = false;
    _loadToken++; // nothing else is loading now
    emit(state.copyWith(
      isPlaying: false,
      isLoading: false,
      hasError: false,
      currentPosition: Duration.zero,
    ));
    await _engine.pause();
    await _engine.seek(Duration.zero);
  }

  // --- Repeat and shuffle -------------------------------------------------

  void _onToggleLoopMode(
      ToggleLoopMode event, Emitter<GlobalAudioPlayerState> emit) {
    final next = nextRepeat(state.repeatMode);
    _engine.setRepeatOne(next == AudioRepeat.one && !state.isAudiobook);
    _settingsBox.put(audioLoopModeKey, repeatToStored(next));
    emit(state.copyWith(repeatMode: next));
  }

  void _setShuffle(bool enabled, Emitter<GlobalAudioPlayerState> emit) {
    _settingsBox.put(audioShuffleModeKey, enabled);
    emit(state.copyWith(isShuffleEnabled: enabled));
  }

  // --- Audiobook speed and sleep timer -------------------------------------

  Future<void> _onSetAudiobookSpeed(
      SetAudiobookSpeed event, Emitter<GlobalAudioPlayerState> emit) async {
    final speed = audiobookSpeeds.contains(event.speed) ? event.speed : 1.0;
    _settingsBox.put(audiobookSpeedKey, speed);
    emit(state.copyWith(audiobookSpeed: speed));
    if (state.isAudiobook) await _engine.setSpeed(speed);
  }

  void _onSetSleepTimer(
      SetSleepTimer event, Emitter<GlobalAudioPlayerState> emit) {
    final minutes = event.minutes;
    if (minutes != null && minutes > 0) {
      _setSleep(SleepTimer.after(Duration(minutes: minutes), _now()), emit);
    } else if (event.endOfChapter) {
      _setSleep(const SleepTimer.endOfChapter(), emit);
    } else {
      _setSleep(null, emit);
    }
  }

  /// Changes the sleep timer, runs its clock, and puts the volume back when it is off.
  void _setSleep(SleepTimer? sleep, Emitter<GlobalAudioPlayerState> emit) {
    _cancelSleepTimer();
    if (sleep == null) {
      emit(state.copyWith(clearSleep: true));
      _engine.setVolume(1);
      return;
    }
    emit(state.copyWith(sleep: sleep));
    if (!sleep.isEndOfChapter) {
      _sleepTimer = Timer.periodic(_sleepTick, (_) {
        if (!isClosed) add(SleepTicked());
      });
    }
  }

  void _cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
  }

  /// Fades the volume out over the last seconds of a timed sleep, then pauses.
  Future<void> _onSleepTicked(
      SleepTicked event, Emitter<GlobalAudioPlayerState> emit) async {
    final sleep = state.sleep;
    if (sleep == null || sleep.isEndOfChapter) return;
    final now = _now();
    if (sleep.isDone(now)) {
      _cancelSleepTimer();
      _wantPlay = false;
      emit(state.copyWith(
          clearSleep: true, isPlaying: _sourceLoading ? false : null));
      await _engine.pause();
      await _engine.setVolume(1);
      return;
    }
    final v = sleep.volumeAt(now);
    if (v < 1) await _engine.setVolume(v);
  }

  // --- Engine events ------------------------------------------------------

  void _onPositionUpdated(
      _PositionUpdated event, Emitter<GlobalAudioPlayerState> emit) {
    // While loading or after an error the shown position is the resume point.
    if (_sourceLoading || state.hasError || state.currentCategory == null) {
      return;
    }
    emit(state.copyWith(currentPosition: event.position));
  }

  Future<void> _onEngineStateUpdated(
      _EngineStateUpdated event, Emitter<GlobalAudioPlayerState> emit) async {
    final s = event.engineState;
    _enginePlaying = s.playing;
    _engineBuffering = s.buffering;
    if (_sourceLoading || state.currentCategory == null) return;
    _sync(emit);

    if (s.phase != EnginePhase.completed) {
      _ended = false;
      return;
    }
    if (_ended || state.hasError) return;
    _ended = true;

    final category = state.currentCategory!;
    final book = state.isAudiobook;
    // Sleep at the end of this chapter: stop here, with the next one ready to resume.
    if (book && (state.sleep?.isEndOfChapter ?? false)) {
      _setSleep(null, emit);
      final next = state.currentIndex + 1;
      if (next < category.audios.length) {
        await _startTrack(category, next, emit, resumeAt: Duration.zero, play: false);
      } else {
        await _stopAtEnd(emit);
      }
      return;
    }
    final action = endedAction(
      repeat: book ? AudioRepeat.off : state.repeatMode,
      index: state.currentIndex,
      length: category.audios.length,
      shuffle: !book && state.isShuffleEnabled,
      random: _random.nextDouble(),
    );
    switch (action) {
      case ReplayTrack():
        _ended = false;
        await _engine.seek(Duration.zero);
        _engine.play();
      case PlayIndex(:final index):
        await _startTrack(category, index, emit);
      case StopPlayback():
        await _stopAtEnd(emit);
    }
  }

  void _onEngineFailed(
      _EngineFailed event, Emitter<GlobalAudioPlayerState> emit) {
    if (_sourceLoading || state.currentCategory == null || state.hasError) {
      return;
    }
    _fail(emit);
    _engine.pause();
  }

  /// Combines the engine's facts into the state's playing / loading flags.
  void _sync(Emitter<GlobalAudioPlayerState> emit) {
    if (state.hasError || state.currentCategory == null) return;
    final playing = _sourceLoading ? _wantPlay : _enginePlaying;
    final loading = _sourceLoading || (_engineBuffering && _enginePlaying);
    emit(state.copyWith(isPlaying: playing, isLoading: loading));
  }

  @override
  Future<void> close() {
    _cancelSleepTimer();
    for (final sub in _subs) {
      sub.cancel();
    }
    _engine.dispose();
    return super.close();
  }
}
