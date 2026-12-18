import 'package:arjun_guruji/features/AudioPlayer/domain/entity/audio.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/entity/category.dart';
import 'package:arjun_guruji/core/i18n/tr.dart';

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

/// The MP3 address: [file] as is when it is a full address, otherwise the file in
/// Firebase Storage under `Audiobooks/<bookId>/`.
String audiobookAudioUrl(String bookId, String file) => file.startsWith('http')
    ? file
    : '$audiobookStorageBase${Uri.encodeComponent('Audiobooks/$bookId/$file')}?alt=media';

/// Last chapter number that is also a chapter of the written book.
const int _lastBookChapter = 37;

class Audiobook {
  final String id;
  final String title;
  final String subtitle;
  final List<AudiobookChapter> chapters;

  /// Cover address (lock screen, and in the app when there is no [coverAsset]).
  final String coverUrl;

  /// A cover bundled with the app, used in the app when set.
  final String? coverAsset;

  /// The title of the same book in Books, when it has one: its contents get a
  /// "Listen to this book" card and its chapters "Listen to this chapter".
  final String? writtenBook;

  /// Audio chapter n is chapter n + [bookChapterOffset] of the written book.
  final int bookChapterOffset;

  /// The last audio chapter that has a written chapter goes with this written
  /// chapter; later audio chapters are audio only. Null: no limit.
  final int? lastBookChapter;

  /// Where the chapter timing files are on the website, when they are there.
  final Uri? timingBase;

  const Audiobook({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.chapters,
    this.coverUrl = gurudaariCoverUrl,
    this.coverAsset,
    this.writtenBook,
    this.bookChapterOffset = 1,
    this.lastBookChapter,
    this.timingBase,
  });

  /// The written book's chapter (1-based) for audio chapter [n], or null when
  /// the chapter exists only as audio (or the book has no written copy).
  int? bookChapterFor(int n) {
    if (writtenBook == null) return null;
    final chapter = n + bookChapterOffset;
    if (chapter < 1) return null;
    final last = lastBookChapter;
    if (last != null && chapter > last) return null;
    return chapter;
  }

  /// Audio chapter for a written book chapter (1-based).
  int audioChapterFor(int bookChapter) => bookChapter - bookChapterOffset;

  /// Is this Books entry the written copy of this audiobook? The app's book
  /// list has no ids, so this goes by the title (and the id in the cover address).
  bool isWrittenBook({required String title, String imageUrl = ''}) {
    final written = writtenBook;
    if (written == null) return false;
    final t = title.toLowerCase();
    return t.contains(written.trim().toLowerCase()) ||
        t.contains(id.toLowerCase()) ||
        imageUrl.toLowerCase().contains(id.toLowerCase());
  }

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
        imageUrl: coverUrl,
        audios: [for (final c in chapters) _track(c)],
      );

  AudioEntity _track(AudiobookChapter c) => AudioEntity(
        id: 'ch${c.n}',
        title: c.title,
        audioUrl: audiobookAudioUrl(id, c.audioFile),
        imageUrl: coverUrl,
        lyrics: '',
        category: '$title · ಅಧ್ಯಾಯ ${c.n}',
        kind: AudioKind.audiobook,
        chapter: c.n,
        knownDuration: c.length,
      );
}

/// Gurudaari's written chapter for audio chapter [n] (see [Audiobook.bookChapterFor]).
int? bookChapterFor(int n) => n + 1 <= _lastBookChapter ? n + 1 : null;

/// Gurudaari's audio chapter for a written chapter (see [Audiobook.audioChapterFor]).
int audioChapterFor(int bookChapter) => bookChapter - 1;

/// Gurudaari as the app knows it before the website's list has loaded.
const String gurudaariTitle = 'ಗುರುದಾರಿ';
const String gurudaariSubtitle = 'ಶ್ರೀ ಅರ್ಜುನ ಗುರೂಜಿಯವರ ಚರಿತ್ರೆ';
const int gurudaariLastBookChapter = _lastBookChapter;

/// "4 h 22 min" / "35 min" style lengths for lists.
String lengthLabel(Duration d, [Tr tr = Tr.en]) {
  final m = (d.inSeconds / 60).round();
  if (m < 60) return tr('len.min', {'m': m});
  return tr('len.hourMin', {'h': m ~/ 60, 'm': m % 60});
}

/// Is this Books entry the Gurudaari book? The app's book list has no ids, so this
/// goes by the title and the cover address.
bool isGurudaariBook({required String title, String imageUrl = ''}) {
  final t = title.toLowerCase();
  return t.contains('gurudaari') ||
      t.contains('ಗುರುದಾರಿ') ||
      imageUrl.toLowerCase().contains('gurudaari');
}
