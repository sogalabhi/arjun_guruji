import 'dart:async';
import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive/hive.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/entity/category.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/queue_rules.dart';
import 'audio_engine.dart';
import 'global_audio_player_event.dart';
import 'global_audio_player_state.dart';

/// Settings-box keys. Shuffle and repeat are remembered between launches.
const String audioLoopModeKey = 'audio_loop_mode';
const String audioShuffleModeKey = 'audio_shuffle_mode';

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
  })  : _settingsBox = settingsBox,
        _engine = engine ?? JustAudioEngine(),
        _random = random ?? Random(),
        super(_savedState(settingsBox)) {
    on<PlayAudio>(_onPlayAudio);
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
      );

  // --- Playing a track ----------------------------------------------------

  Future<void> _onPlayAudio(
      PlayAudio event, Emitter<GlobalAudioPlayerState> emit) async {
    final already = state.isCurrent(event.category, event.index);
    if (already && !event.fresh) {
      if (state.hasError) return _retry(emit);
      if (!state.isPlaying) await _resume(emit);
      return;
    }
    await _startTrack(event.category, event.index, emit);
  }

  /// Loads and plays track [index]. [resumeAt] continues from that position.
  Future<void> _startTrack(
    CategoryEntity category,
    int index,
    Emitter<GlobalAudioPlayerState> emit, {
    Duration? resumeAt,
  }) async {
    if (index < 0 || index >= category.audios.length) return;
    final audio = category.audios[index];
    final token = ++_loadToken;
    _ended = false;
    _sourceLoading = true;
    _wantPlay = true;
    emit(state.copyWith(
      currentCategory: category,
      currentIndex: index,
      isLoading: true,
      isPlaying: true,
      hasError: false,
      currentPosition: resumeAt ?? Duration.zero,
      totalDuration: Duration.zero,
    ));

    try {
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
    emit(state.copyWith(
      currentPosition: Duration.zero,
      totalDuration: Duration.zero,
      isPlaying: false,
      isLoading: false,
      hasError: false,
      // Clears the track so the mini player hides. copyWith ignores a plain null.
      clearCurrentCategory: true,
    ));
    await _engine.stop();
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
    final target = nextIndex(
      index: state.currentIndex,
      length: category.audios.length,
      shuffle: state.isShuffleEnabled,
      repeat: state.repeatMode,
      random: _random.nextDouble(),
    );
    if (target == null) {
      await _stopAtEnd(emit);
    } else {
      await _startTrack(category, target, emit);
    }
  }

  Future<void> _onPlayPreviousAudio(
      PlayPreviousAudio event, Emitter<GlobalAudioPlayerState> emit) async {
    final category = state.currentCategory;
    if (category == null || category.audios.isEmpty) return;
    final action = previousAction(
      position: state.currentPosition,
      index: state.currentIndex,
      length: category.audios.length,
      shuffle: state.isShuffleEnabled,
      random: _random.nextDouble(),
    );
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
    _engine.setRepeatOne(next == AudioRepeat.one);
    _settingsBox.put(audioLoopModeKey, repeatToStored(next));
    emit(state.copyWith(repeatMode: next));
  }

  void _setShuffle(bool enabled, Emitter<GlobalAudioPlayerState> emit) {
    _settingsBox.put(audioShuffleModeKey, enabled);
    emit(state.copyWith(isShuffleEnabled: enabled));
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
    final action = endedAction(
      repeat: state.repeatMode,
      index: state.currentIndex,
      length: category.audios.length,
      shuffle: state.isShuffleEnabled,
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
    for (final sub in _subs) {
      sub.cancel();
    }
    _engine.dispose();
    return super.close();
  }
}
