import 'package:arjun_guruji/features/AudioPlayer/domain/entity/audio.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/entity/category.dart';

/// One audio chapter. Chapter 0 is the preface; the last one is "ಚರಿತ್ರೆಯ ಕುರಿತು".
class AudiobookChapter {
  /// The chapter number used in links and progress (0, 1, ... 37).
  final int n;
  final String title;

  /// Seconds.
  final double duration;
  final String audioFile;
  final String timingFile;

  const AudiobookChapter({
    required this.n,
    required this.title,
    required this.duration,
    required this.audioFile,
    required this.timingFile,
  });

  Duration get length => Duration(milliseconds: (duration * 1000).round());
}

/// Where the MP3s are: Firebase Storage, the same files the website plays.
const String audiobookStorageBase =
    'https://firebasestorage.googleapis.com/v0/b/arjun-guruji-app.appspot.com/o/';

/// Cover shown on the lock screen (a bundled copy is used inside the app).
const String gurudaariCoverUrl =
    'https://firebasestorage.googleapis.com/v0/b/arjun-guruji-app.appspot.com/o/Books%2Fimages%2Fbookgurudaari.jpg?alt=media&token=efa44a7c-6cea-42b2-9b1e-4d398c156955';

/// The bundled cover.
const String gurudaariCoverAsset = 'assets/bookgurudaari.png';

String audiobookAudioUrl(String bookId, String file) =>
    '${audiobookStorageBase}${Uri.encodeComponent('Audiobooks/$bookId/$file')}?alt=media';

/// Last chapter number that is also a chapter of the written book.
const int _lastBookChapter = 37;

class Audiobook {
  final String id;
  final String title;
  final String subtitle;
  final List<AudiobookChapter> chapters;

  const Audiobook({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.chapters,
  });

  /// The id of the player queue that carries this book.
  String get categoryId => 'audiobook:$id';

  double get totalSeconds => chapters.fold(0.0, (s, c) => s + c.duration);
  Duration get totalLength =>
      Duration(milliseconds: (totalSeconds * 1000).round());

  AudiobookChapter? chapter(int n) {
    for (final c in chapters) {
      if (c.n == n) return c;
    }
    return null;
  }

  int indexOf(int n) => chapters.indexWhere((c) => c.n == n);

  /// The whole book as one queue for the global player. Track ids are `ch<n>`.
  CategoryEntity get queue => CategoryEntity(
        id: categoryId,
        name: title,
        imageUrl: gurudaariCoverUrl,
        audios: [for (final c in chapters) _track(c)],
      );

  AudioEntity _track(AudiobookChapter c) => AudioEntity(
        id: 'ch${c.n}',
        title: c.title,
        audioUrl: audiobookAudioUrl(id, c.audioFile),
        imageUrl: gurudaariCoverUrl,
        lyrics: '',
        category: '$title · ಅಧ್ಯಾಯ ${c.n}',
        kind: AudioKind.audiobook,
        chapter: c.n,
        knownDuration: c.length,
      );
}

/// The written book's chapter (1-based) for audio chapter [n], or null when the
/// chapter exists only as audio.
int? bookChapterFor(int n) => n + 1 <= _lastBookChapter ? n + 1 : null;

/// Audio chapter for a written book chapter (1-based).
int audioChapterFor(int bookChapter) => bookChapter - 1;

/// "4 h 22 min" / "35 min" style lengths for lists.
String lengthLabel(Duration d) {
  final m = (d.inSeconds / 60).round();
  if (m < 60) return '$m min';
  return '${m ~/ 60} h ${m % 60} min';
}

/// Is this Books entry the Gurudaari book? The app's book list has no ids, so this
/// goes by the title and the cover address.
bool isGurudaariBook({required String title, String imageUrl = ''}) {
  final t = title.toLowerCase();
  return t.contains('gurudaari') ||
      t.contains('ಗುರುದಾರಿ') ||
      imageUrl.toLowerCase().contains('gurudaari');
}
