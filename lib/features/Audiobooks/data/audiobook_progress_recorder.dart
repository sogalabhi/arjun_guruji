import 'dart:async';

import 'package:arjun_guruji/features/AudioPlayer/domain/entity/audio.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_bloc.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_state.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/audiobook_progress.dart';
import 'package:flutter/widgets.dart';

/// Saves the listener's place in an audiobook wherever it is playing (read-along screen,
/// mini player, lock screen, in the background) by watching the global player.
/// Ported from the website's `ProgressSaver.jsx`.
class AudiobookProgressRecorder {
  /// How often a playing chapter's place is saved.
  static const Duration every = Duration(seconds: 5);

  final AudiobookProgressStore _store;
  final DateTime Function() _now;
  StreamSubscription<GlobalAudioPlayerState>? _sub;
  _Lifecycle? _lifecycle;

  // The chapter being followed, and the last place seen in it.
  AudioEntity? _track;
  String _bookId = '';
  double _position = 0;
  // This chapter has actually played since it was loaded, so the 0:00 before the resume
  // seek never overwrites the saved place.
  bool _played = false;
  DateTime _savedAt = DateTime.fromMillisecondsSinceEpoch(0);

  AudiobookProgressRecorder(this._store, {DateTime Function()? now})
      : _now = now ?? DateTime.now;

  /// Starts watching [bloc]. With [watchLifecycle] the place is also saved when the app
  /// goes to the background or is closed.
  void attach(GlobalAudioPlayerBloc bloc, {bool watchLifecycle = true}) {
    _sub?.cancel();
    _sub = bloc.stream.listen(onState);
    if (watchLifecycle && _lifecycle == null) {
      _lifecycle = _Lifecycle(flush);
      WidgetsBinding.instance.addObserver(_lifecycle!);
    }
  }

  void dispose() {
    _sub?.cancel();
    if (_lifecycle != null) {
      WidgetsBinding.instance.removeObserver(_lifecycle!);
      _lifecycle = null;
    }
  }

  void _save(AudioEntity t, double seconds) {
    final duration = (t.knownDuration?.inMilliseconds ?? 0) / 1000;
    final finished = duration > 0 && seconds >= duration - endSlack;
    _store.save(_bookId, t.chapter ?? 0, finished ? duration : seconds);
    _savedAt = _now();
  }

  /// Saves the place now (the app is leaving the screen).
  void flush() {
    final t = _track;
    if (t != null && _played) _save(t, _position);
  }

  void onState(GlobalAudioPlayerState s) {
    final audio = s.currentAudio;
    final book = audio != null && audio.isAudiobook ? audio : null;

    // Another chapter (or nothing) now: close off the one before.
    if (!identical(_track, book) && _track?.id != book?.id) {
      flush();
      _track = book;
      _bookId = _bookIdOf(s);
      _position = 0;
      _played = false;
    }
    if (book == null) return;

    final playing = s.isPlaying && !s.isLoading && !s.hasError;
    if (playing) _played = true;
    if (!_played) return;

    final duration = (book.knownDuration?.inMilliseconds ?? 0) / 1000;
    final position = s.currentPosition.inMilliseconds / 1000;
    // The last chapter ending rewinds to 0:00: that is "finished", not "back to the start".
    final rewoundAtEnd =
        position < 1 && _position >= duration - endSlack && duration > 0;
    if (rewoundAtEnd) {
      _save(book, duration);
      _played = false;
      _position = 0;
      return;
    }
    _position = position;
    if (!s.isPlaying || _now().difference(_savedAt) > every) {
      _save(book, position);
    }
  }

  static String _bookIdOf(GlobalAudioPlayerState s) {
    final id = s.currentCategory?.id ?? '';
    return id.startsWith('audiobook:') ? id.substring('audiobook:'.length) : id;
  }
}

class _Lifecycle with WidgetsBindingObserver {
  final VoidCallback _flush;
  _Lifecycle(this._flush);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _flush();
  }
}
