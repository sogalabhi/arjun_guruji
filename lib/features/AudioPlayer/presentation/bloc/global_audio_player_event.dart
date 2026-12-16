import 'package:equatable/equatable.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/entity/category.dart';

abstract class GlobalAudioPlayerEvent extends Equatable {
  const GlobalAudioPlayerEvent();

  @override
  List<Object?> get props => [];
}

/// Plays track [index] of [category]. If it is already loaded this just
/// resumes it (or retries after an error); [fresh] restarts it instead.
///
/// [at] starts (or, for the loaded track, jumps to) that position; audiobooks use it
/// to resume where the listener stopped.
class PlayAudio extends GlobalAudioPlayerEvent {
  final CategoryEntity category;
  final int index;
  final bool fresh;
  final Duration? at;

  const PlayAudio(
      {required this.category,
      required this.index,
      this.fresh = false,
      this.at});

  @override
  List<Object?> get props => [category, index, fresh, at];
}

/// Loads track [index] of [category] at [at] without playing it, so the mini player and
/// lock screen know it (audiobook chapters opening paused at the saved place).
class LoadAudio extends GlobalAudioPlayerEvent {
  final CategoryEntity category;
  final int index;
  final Duration? at;

  const LoadAudio({required this.category, required this.index, this.at});

  @override
  List<Object?> get props => [category, index, at];
}

/// Sets the audiobook speed (0.75, 1, 1.25, 1.5 or 2). Music is not affected.
class SetAudiobookSpeed extends GlobalAudioPlayerEvent {
  final double speed;

  const SetAudiobookSpeed(this.speed);

  @override
  List<Object?> get props => [speed];
}

/// Sets the sleep timer: [minutes], or [endOfChapter]; neither turns it off.
class SetSleepTimer extends GlobalAudioPlayerEvent {
  final int? minutes;
  final bool endOfChapter;

  const SetSleepTimer({this.minutes, this.endOfChapter = false});

  const SetSleepTimer.off() : this();

  @override
  List<Object?> get props => [minutes, endOfChapter];
}

/// The sleep timer's clock ticking. Public so tests can drive it with their own clock.
class SleepTicked extends GlobalAudioPlayerEvent {}

class PauseAudio extends GlobalAudioPlayerEvent {}

/// Play, or Try again after an error.
class ResumeAudio extends GlobalAudioPlayerEvent {}

/// Reloads the current track and plays from the same position.
class RetryAudio extends GlobalAudioPlayerEvent {}

/// Stops and clears the queue, so the mini player goes away.
class StopAudio extends GlobalAudioPlayerEvent {}

class SeekAudio extends GlobalAudioPlayerEvent {
  final Duration position;

  const SeekAudio(this.position);

  @override
  List<Object?> get props => [position];
}

/// Back 10 s (negative) or Forward 10 s (positive).
class SkipAudio extends GlobalAudioPlayerEvent {
  final Duration offset;

  const SkipAudio(this.offset);

  @override
  List<Object?> get props => [offset];
}

class PlayNextAudio extends GlobalAudioPlayerEvent {}

class PlayPreviousAudio extends GlobalAudioPlayerEvent {}

/// Repeat: Off -> All -> One -> Off.
class ToggleLoopMode extends GlobalAudioPlayerEvent {}

class ToggleShuffleMode extends GlobalAudioPlayerEvent {}

class SetShuffleMode extends GlobalAudioPlayerEvent {
  final bool enabled;

  const SetShuffleMode(this.enabled);

  @override
  List<Object?> get props => [enabled];
}

class SetPlayerPageOpen extends GlobalAudioPlayerEvent {
  final bool isOpen;

  const SetPlayerPageOpen(this.isOpen);

  @override
  List<Object?> get props => [isOpen];
}
