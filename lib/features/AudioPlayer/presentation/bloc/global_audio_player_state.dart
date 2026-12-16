import 'package:equatable/equatable.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/entity/audio.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/entity/category.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/queue_rules.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/sleep_timer.dart';

class GlobalAudioPlayerState extends Equatable {
  /// Playback is wanted: playing, or loading a track that will play.
  final bool isPlaying;
  final bool isLoading;

  /// The current track could not be played; Try again resumes at [currentPosition].
  final bool hasError;
  final Duration currentPosition;
  final Duration totalDuration;
  final CategoryEntity? currentCategory;
  final int currentIndex;
  final AudioRepeat repeatMode;
  final bool isShuffleEnabled;
  final bool isPlayerPageOpen;

  /// Audiobook listening speed, remembered between launches. Music always plays at 1x.
  final double audiobookSpeed;

  /// The audiobook sleep timer, or null when it is off.
  final SleepTimer? sleep;

  const GlobalAudioPlayerState({
    this.isPlaying = false,
    this.isLoading = false,
    this.hasError = false,
    this.currentPosition = Duration.zero,
    this.totalDuration = Duration.zero,
    this.currentCategory,
    this.currentIndex = 0,
    this.repeatMode = AudioRepeat.off,
    this.isShuffleEnabled = false,
    this.isPlayerPageOpen = false,
    this.audiobookSpeed = 1.0,
    this.sleep,
  });

  /// The loaded track is an audiobook chapter.
  bool get isAudiobook => currentAudio?.isAudiobook ?? false;

  AudioEntity? get currentAudio {
    if (currentCategory != null &&
        currentIndex >= 0 &&
        currentIndex < currentCategory!.audios.length) {
      return currentCategory!.audios[currentIndex];
    }
    return null;
  }

  /// True when [index] of [category] is the loaded track.
  bool isCurrent(CategoryEntity category, int index) =>
      currentCategory?.id == category.id && currentIndex == index;

  GlobalAudioPlayerState copyWith({
    bool? isPlaying,
    bool? isLoading,
    bool? hasError,
    Duration? currentPosition,
    Duration? totalDuration,
    CategoryEntity? currentCategory,
    bool clearCurrentCategory = false,
    int? currentIndex,
    AudioRepeat? repeatMode,
    bool? isShuffleEnabled,
    bool? isPlayerPageOpen,
    double? audiobookSpeed,
    SleepTimer? sleep,
    bool clearSleep = false,
  }) {
    return GlobalAudioPlayerState(
      isPlaying: isPlaying ?? this.isPlaying,
      isLoading: isLoading ?? this.isLoading,
      hasError: hasError ?? this.hasError,
      currentPosition: currentPosition ?? this.currentPosition,
      totalDuration: totalDuration ?? this.totalDuration,
      // Passing null alone keeps the current category; clearCurrentCategory is needed to remove it.
      currentCategory: clearCurrentCategory
          ? null
          : (currentCategory ?? this.currentCategory),
      currentIndex: currentIndex ?? this.currentIndex,
      repeatMode: repeatMode ?? this.repeatMode,
      isShuffleEnabled: isShuffleEnabled ?? this.isShuffleEnabled,
      isPlayerPageOpen: isPlayerPageOpen ?? this.isPlayerPageOpen,
      audiobookSpeed: audiobookSpeed ?? this.audiobookSpeed,
      sleep: clearSleep ? null : (sleep ?? this.sleep),
    );
  }

  @override
  List<Object?> get props => [
        isPlaying,
        isLoading,
        hasError,
        currentPosition,
        totalDuration,
        currentCategory,
        currentIndex,
        repeatMode,
        isShuffleEnabled,
        isPlayerPageOpen,
        audiobookSpeed,
        sleep,
      ];
}
