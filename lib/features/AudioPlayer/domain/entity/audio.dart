import 'package:arjun_guruji/core/i18n/tr.dart';

/// Shown where a track has no title (one live track has an empty title).
const String untitledTrack = 'Untitled track';

/// Music tracks shuffle, repeat and play at normal speed; audiobook chapters
/// play in order, never shuffle or repeat, and use the audiobook speed.
enum AudioKind { music, audiobook }

class AudioEntity {
  final String id;
  final String title;
  final String audioUrl;
  final String imageUrl;
  final String lyrics;
  final String category;

  /// Audiobook chapters only: the kind, the chapter number (0 is the preface) and the
  /// length from the book's index, so the bar shows it before the file has loaded.
  final AudioKind kind;
  final int? chapter;
  final Duration? knownDuration;

  AudioEntity({
    required this.id,
    required this.title,
    required this.audioUrl,
    required this.imageUrl,
    required this.lyrics,
    required this.category,
    this.kind = AudioKind.music,
    this.chapter,
    this.knownDuration,
  });

  bool get isAudiobook => kind == AudioKind.audiobook;

  /// The title to show and to put on the lock screen: never empty.
  String get displayTitle =>
      title.trim().isEmpty ? untitledTrack : title.trim();

  /// [displayTitle] with the fallback in the app language.
  String displayTitleIn(Tr tr) =>
      title.trim().isEmpty ? tr('audio.untitled') : title.trim();

  bool get hasLyrics => lyrics.trim().isNotEmpty;

  /// A track without an audio URL cannot be played, so lists drop it.
  bool get isPlayable => audioUrl.trim().isNotEmpty;
}

/// Keeps the tracks that can be played, in their original order.
List<AudioEntity> playableAudios(Iterable<AudioEntity> audios) =>
    audios.where((a) => a.isPlayable).toList();
