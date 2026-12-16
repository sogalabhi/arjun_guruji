import 'dart:async';
import 'dart:io';

import 'package:hive/hive.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/entity/audio.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/entity/category.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/audio_engine.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_bloc.dart';

AudioEntity fakeTrack(int n,
        {String? title, String lyrics = '', String url = 'https://x/a.mp3'}) =>
    AudioEntity(
      id: 'a$n',
      title: title ?? 'Track $n',
      audioUrl: url,
      imageUrl: '',
      lyrics: lyrics,
      category: 'Arati',
    );

CategoryEntity fakeCategory({List<AudioEntity>? audios, String id = 'cat'}) =>
    CategoryEntity(
      id: id,
      name: 'Arati',
      imageUrl: '',
      audios: audios ?? [for (var i = 1; i <= 3; i++) fakeTrack(i)],
    );

/// An engine with no sound. Tests drive it by hand.
class FakeAudioEngine implements AudioEngine {
  final _position = StreamController<Duration>.broadcast();
  final _duration = StreamController<Duration?>.broadcast();
  final _state = StreamController<EngineState>.broadcast();
  final _errors = StreamController<Object>.broadcast();

  final List<String> log = [];
  AudioEntity? loaded;
  Duration? loadedAt;
  bool playing = false;
  bool repeatOne = false;
  double speed = 1.0;
  double volume = 1.0;
  Duration seekedTo = Duration.zero;

  /// Set to make the next load fail.
  bool failLoad = false;

  /// Set to hold loads until [finishLoad] is called.
  Completer<void>? loadGate;

  @override
  Stream<Duration> get positionStream => _position.stream;
  @override
  Stream<Duration?> get durationStream => _duration.stream;
  @override
  Stream<EngineState> get stateStream => _state.stream;
  @override
  Stream<Object> get errorStream => _errors.stream;

  @override
  Future<void> load(AudioEntity audio, {Duration? initialPosition}) async {
    log.add('load ${audio.id}');
    final gate = loadGate;
    if (gate != null) await gate.future;
    if (failLoad) throw Exception('offline');
    loaded = audio;
    loadedAt = initialPosition;
    _state.add(EngineState(playing: playing, phase: EnginePhase.ready));
  }

  void finishLoad() {
    loadGate?.complete();
    loadGate = null;
  }

  @override
  void play() {
    log.add('play');
    playing = true;
    _state.add(const EngineState(playing: true, phase: EnginePhase.ready));
  }

  @override
  Future<void> pause() async {
    log.add('pause');
    playing = false;
    _state.add(const EngineState(playing: false, phase: EnginePhase.ready));
  }

  @override
  Future<void> seek(Duration position) async {
    log.add('seek ${position.inSeconds}');
    seekedTo = position;
  }

  @override
  Future<void> stop() async {
    log.add('stop');
    playing = false;
  }

  @override
  Future<void> setRepeatOne(bool on) async => repeatOne = on;

  @override
  Future<void> setSpeed(double value) async => speed = value;

  @override
  Future<void> setVolume(double value) async => volume = value;

  @override
  Future<void> dispose() async {}

  // --- test helpers ---
  void emitPosition(Duration d) => _position.add(d);
  void emitDuration(Duration d) => _duration.add(d);

  /// The track ends. Like just_audio, `playing` stays true until someone pauses.
  void complete() =>
      _state.add(EngineState(playing: playing, phase: EnginePhase.completed));
  void fail() => _errors.add(Exception('network lost'));
}

Future<Box> openTestBox() async {
  final dir = await Directory.systemTemp.createTemp('audio_test_hive');
  Hive.init(dir.path);
  return Hive.openBox('settingsBox_${dir.path.hashCode}');
}

GlobalAudioPlayerBloc makeBloc(FakeAudioEngine engine, Box box) =>
    GlobalAudioPlayerBloc(settingsBox: box, engine: engine);

/// Lets queued bloc events and stream callbacks run.
Future<void> settle() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

/// Just enough of a Hive box, in memory. Widget tests cannot wait for real files.
class MemoryBox implements Box {
  final Map<dynamic, dynamic> data = {};

  @override
  dynamic get(dynamic key, {dynamic defaultValue}) =>
      data.containsKey(key) ? data[key] : defaultValue;

  @override
  Future<void> put(dynamic key, dynamic value) async => data[key] = value;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}
