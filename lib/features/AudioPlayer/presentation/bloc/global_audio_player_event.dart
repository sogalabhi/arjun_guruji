import 'package:equatable/equatable.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/entity/category.dart';

abstract class GlobalAudioPlayerEvent extends Equatable {
  const GlobalAudioPlayerEvent();

  @override
  List<Object?> get props => [];
}

/// Plays track [index] of [category]. If it is already loaded this just
/// resumes it (or retries after an error); [fresh] restarts it instead.
class PlayAudio extends GlobalAudioPlayerEvent {
  final CategoryEntity category;
  final int index;
  final bool fresh;

  const PlayAudio(
      {required this.category, required this.index, this.fresh = false});

  @override
  List<Object?> get props => [category, index, fresh];
}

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
