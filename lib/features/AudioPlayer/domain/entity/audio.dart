/// Shown where a track has no title (one live track has an empty title).
const String untitledTrack = 'Untitled track';

class AudioEntity {
  final String id;
  final String title;
  final String audioUrl;
  final String imageUrl;
  final String lyrics;
  final String category;

  AudioEntity({
    required this.id,
    required this.title,
    required this.audioUrl,
    required this.imageUrl,
    required this.lyrics,
    required this.category,
  });

  /// The title to show and to put on the lock screen: never empty.
  String get displayTitle =>
      title.trim().isEmpty ? untitledTrack : title.trim();

  bool get hasLyrics => lyrics.trim().isNotEmpty;

  /// A track without an audio URL cannot be played, so lists drop it.
  bool get isPlayable => audioUrl.trim().isNotEmpty;
}

/// Keeps the tracks that can be played, in their original order.
List<AudioEntity> playableAudios(Iterable<AudioEntity> audios) =>
    audios.where((a) => a.isPlayable).toList();
