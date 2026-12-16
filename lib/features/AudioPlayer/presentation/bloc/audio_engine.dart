import 'dart:async';

import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/entity/audio.dart';

/// What the engine is doing with the loaded source.
enum EnginePhase { idle, loading, ready, completed }

class EngineState {
  /// True when playback is wanted (even while still buffering).
  final bool playing;
  final EnginePhase phase;

  /// True while loading or re-buffering.
  final bool buffering;

  const EngineState({
    required this.playing,
    required this.phase,
    this.buffering = false,
  });
}

/// The small part of an audio player the bloc needs. The app uses
/// [JustAudioEngine]; tests use a fake, so no real audio is needed.
abstract class AudioEngine {
  Stream<Duration> get positionStream;
  Stream<Duration?> get durationStream;
  Stream<EngineState> get stateStream;

  /// Playback errors after a track has loaded (a dropped connection).
  Stream<Object> get errorStream;

  /// Loads [audio] without playing it. Throws if it cannot be loaded.
  Future<void> load(AudioEntity audio, {Duration? initialPosition});

  /// Starts or resumes playback. Returns at once, not when playback ends.
  void play();
  Future<void> pause();
  Future<void> seek(Duration position);
  Future<void> stop();

  /// Native single-track loop: it keeps working with the screen locked.
  Future<void> setRepeatOne(bool on);

  /// Playback speed (audiobooks); 1.0 for music.
  Future<void> setSpeed(double speed);

  /// Volume from 0 to 1 (the audiobook sleep timer fades it out).
  Future<void> setVolume(double volume);
  Future<void> dispose();
}

class JustAudioEngine implements AudioEngine {
  final AudioPlayer _player = AudioPlayer();

  @override
  Stream<Duration> get positionStream => _player.positionStream;

  @override
  Stream<Duration?> get durationStream => _player.durationStream;

  @override
  Stream<EngineState> get stateStream => _player.playerStateStream.map((s) {
        final phase = switch (s.processingState) {
          ProcessingState.idle => EnginePhase.idle,
          ProcessingState.loading => EnginePhase.loading,
          ProcessingState.buffering => EnginePhase.ready,
          ProcessingState.ready => EnginePhase.ready,
          ProcessingState.completed => EnginePhase.completed,
        };
        return EngineState(
          playing: s.playing,
          phase: phase,
          buffering: s.processingState == ProcessingState.loading ||
              s.processingState == ProcessingState.buffering,
        );
      });

  // Errors arrive on the playback event stream as stream errors.
  @override
  late final Stream<Object> errorStream = _errors();

  Stream<Object> _errors() {
    final controller = StreamController<Object>.broadcast();
    _player.playbackEventStream.listen((_) {},
        onError: (Object e, StackTrace _) {
      controller.add(e);
    });
    return controller.stream;
  }

  @override
  Future<void> load(AudioEntity audio, {Duration? initialPosition}) async {
    final art = audio.imageUrl.trim();
    await _player.setAudioSource(
      AudioSource.uri(
        Uri.parse(audio.audioUrl),
        tag: MediaItem(
          id: audio.id,
          title: audio.displayTitle,
          artist: audio.category,
          artUri: art.isEmpty ? null : Uri.tryParse(art),
        ),
      ),
      initialPosition: initialPosition,
    );
  }

  @override
  void play() {
    // play() completes only when playback pauses or ends, so do not await it.
    _player.play().catchError((Object _) {});
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> setRepeatOne(bool on) =>
      _player.setLoopMode(on ? LoopMode.one : LoopMode.off);

  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);

  @override
  Future<void> dispose() => _player.dispose();
}
