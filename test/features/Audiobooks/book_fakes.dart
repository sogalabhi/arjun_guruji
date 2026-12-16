import 'package:arjun_guruji/features/AudioPlayer/domain/entity/audio.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/entity/category.dart';

/// A short audiobook queue for the player tests: chapters of ten minutes.
CategoryEntity bookQueue({int chapters = 3}) => CategoryEntity(
      id: 'audiobook:gurudaari',
      name: 'ಗುರುದಾರಿ',
      imageUrl: '',
      audios: [
        for (var n = 0; n < chapters; n++)
          AudioEntity(
            id: 'ch$n',
            title: 'Chapter $n',
            audioUrl: 'https://x/chap$n.mp3',
            imageUrl: '',
            lyrics: '',
            category: 'ಗುರುದಾರಿ · ಅಧ್ಯಾಯ $n',
            kind: AudioKind.audiobook,
            chapter: n,
            knownDuration: const Duration(minutes: 10),
          ),
      ],
    );
