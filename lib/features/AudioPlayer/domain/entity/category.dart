import 'package:arjun_guruji/features/AudioPlayer/domain/entity/audio.dart';

/// "1 track" / "4 tracks".
String tracksLabel(int count) => '$count ${count == 1 ? 'track' : 'tracks'}';

class CategoryEntity {
  final String id;
  final String name;
  final String imageUrl;
  final List<AudioEntity> audios;

  const CategoryEntity({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.audios,
  });

  /// An audiobook's chapters (see Audiobooks), not a music category.
  bool get isAudiobook => id.startsWith('audiobook:');

  String get trackCountLabel => tracksLabel(audios.length);
}
