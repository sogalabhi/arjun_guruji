import 'dart:convert';

import 'package:arjun_guruji/features/Audiobooks/domain/audiobook.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/segments.dart';
import 'package:arjun_guruji/features/Gallery/data/gallery_repository.dart'
    show TextFetcher, fetchTextWithDio;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A chapter's text with its timings.
class ChapterText {
  final AudiobookChapter chapter;
  final List<Segment> segments;
  const ChapterText(this.chapter, this.segments);
}

/// Gets the audiobook list as JSON: `{"books": [{id, title, subtitle, cover,
/// writtenBook, bookChapterOffset, lastBookChapter, chapters: [...]}]}`.
typedef AudiobookListLoader = Future<String> Function();

/// The audiobook list from Firestore: the `Audiobooks` collection, one
/// document per book (its id is the book id), hidden ones left out, in
/// `order`. Adding a book there adds it to the app, with no app update.
Future<String> loadAudiobooksFromFirestore() async {
  final snap = await FirebaseFirestore.instance
      .collection('Audiobooks')
      .get()
      .timeout(const Duration(seconds: 12));
  final docs = [
    for (final d in snap.docs)
      if (d.data()['visible'] != false && d.data()['chapters'] is List)
        {...d.data(), 'id': d.id},
  ]..sort((a, b) =>
      ((a['order'] as num?) ?? 0).compareTo((b['order'] as num?) ?? 0));
  return jsonEncode({
    'books': [
      for (final d in docs)
        {
          for (final k in const [
            'id',
            'title',
            'subtitle',
            'cover',
            'writtenBook',
            'bookChapterOffset',
            'lastBookChapter',
            'chapters',
          ])
            if (d[k] != null) k: d[k],
        },
    ],
  });
}

/// Reads the audiobook list and chapter timings. The app's catalogue
/// ([instance]) gets the list from Firestore and the timing files from
/// Storage (`Audiobooks/<id>/`), keeping the last good copy of each; with
/// neither, it uses the Gurudaari copy bundled in `assets/audiobooks/`. A
/// catalogue made without [load] (as in tests) reads only the bundled copy.
class AudiobookCatalog {
  final AssetBundle _bundle;
  final String _folder;
  final AudiobookListLoader? _load;
  final TextFetcher? _fetch;
  final Future<SharedPreferences> Function() _prefs;

  AudiobookCatalog({
    AssetBundle? bundle,
    String folder = 'assets/audiobooks/gurudaari',
    AudiobookListLoader? load,
    TextFetcher? fetch,
    Future<SharedPreferences> Function()? prefs,
  })  : _bundle = bundle ?? rootBundle,
        _folder = folder,
        _load = load,
        _fetch = fetch,
        _prefs = prefs ?? SharedPreferences.getInstance;

  /// The app's catalogue. Tests can build their own.
  static final AudiobookCatalog instance = AudiobookCatalog(
    load: loadAudiobooksFromFirestore,
    fetch: fetchTextWithDio,
  );

  static const String gurudaariId = 'gurudaari';
  static const String gurudaariSubtitle = 'ಶ್ರೀ ಅರ್ಜುನ ಗುರೂಜಿಯವರ ಚರಿತ್ರೆ';
  static const String indexKey = 'audiobook_index_v1';
  static String timingKey(String bookId, String file) =>
      'audiobook_timing_v1:$bookId/$file';

  /// Gurudaari before any list has loaded (no chapters): enough to link the
  /// written book to its audiobook.
  static const Audiobook gurudaari = Audiobook(
    id: gurudaariId,
    title: gurudaariTitle,
    subtitle: gurudaariSubtitle,
    chapters: [],
    coverAsset: gurudaariCoverAsset,
    writtenBook: gurudaariTitle,
    lastBookChapter: gurudaariLastBookChapter,
  );

  Future<List<Audiobook>>? _books;
  List<Audiobook> _known = const [gurudaari];
  final Map<String, ChapterText> _chapters = {};

  /// Every audiobook. The result is cached.
  Future<List<Audiobook>> books() => _books ??= _loadBooks();

  Future<Audiobook?> book(String id) async {
    for (final b in await books()) {
      if (b.id == id) return b;
    }
    return null;
  }

  /// The audiobook whose written copy is the Books entry [title], from the last
  /// list loaded (Gurudaari before any has). Null when the book has none.
  Audiobook? forWrittenBook({required String title, String imageUrl = ''}) {
    for (final b in _known) {
      if (b.isWrittenBook(title: title, imageUrl: imageUrl)) return b;
    }
    return null;
  }

  Future<List<Audiobook>> _loadBooks() async {
    try {
      final books = await _loadList();
      _known = books;
      return books;
    } catch (_) {
      _books = null; // let the next call try again
      rethrow;
    }
  }

  Future<List<Audiobook>> _loadList() async {
    final load = _load;
    if (load != null) {
      try {
        final text = await load().timeout(const Duration(seconds: 15));
        final books = parseIndex(text);
        if (books.isNotEmpty) {
          await (await _prefs()).setString(indexKey, text);
          return books;
        }
      } catch (_) {
        // Offline: use the saved list.
      }
      try {
        final saved = (await _prefs()).getString(indexKey);
        if (saved != null) {
          final books = parseIndex(saved);
          if (books.isNotEmpty) return books;
        }
      } catch (_) {}
    }
    return [await _bundledGurudaari()];
  }

  /// Reads the list (see [AudiobookListLoader]).
  List<Audiobook> parseIndex(String text) {
    final json = jsonDecode(text) as Map<String, dynamic>;
    return [
      for (final b in json['books'] as List)
        if (b is Map<String, dynamic>) _bookFromJson(b),
    ];
  }

  Audiobook _bookFromJson(Map<String, dynamic> b) {
    final id = b['id'] as String;
    final written = b['writtenBook'] as String?;
    return Audiobook(
      id: id,
      title: b['title'] as String,
      subtitle: b['subtitle'] as String? ?? '',
      coverUrl: b['cover'] as String? ?? '',
      coverAsset: id == gurudaariId ? gurudaariCoverAsset : null,
      writtenBook: (written == null || written.trim().isEmpty) ? null : written,
      bookChapterOffset: (b['bookChapterOffset'] as num?)?.toInt() ?? 1,
      lastBookChapter: (b['lastBookChapter'] as num?)?.toInt(),
      chapters: [
        for (final c in b['chapters'] as List) _chapterFromJson(c as Map),
      ],
    );
  }

  AudiobookChapter _chapterFromJson(Map c) => AudiobookChapter(
        n: (c['chapter'] as num).toInt(),
        title: c['title'] as String,
        duration: (c['duration'] as num).toDouble(),
        audioFile: c['audio'] as String,
        timingFile: c['timestamps'] as String,
      );

  Future<Audiobook> _bundledGurudaari() async {
    final raw = await _bundle.loadString('$_folder/index.json');
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return Audiobook(
      id: gurudaariId,
      title: json['book'] as String,
      subtitle: gurudaariSubtitle,
      coverAsset: gurudaariCoverAsset,
      writtenBook: gurudaariTitle,
      lastBookChapter: gurudaariLastBookChapter,
      chapters: [
        for (final c in json['chapters'] as List) _chapterFromJson(c as Map),
      ],
    );
  }

  /// The timed text of audio chapter [n], or null for an unknown chapter.
  /// Throws if the file cannot be read.
  Future<ChapterText?> chapterText(String bookId, int n) async {
    final key = '$bookId/$n';
    final cached = _chapters[key];
    if (cached != null) return cached;
    final loaded = await _loadChapter(bookId, n);
    if (loaded != null) _chapters[key] = loaded;
    return loaded;
  }

  Future<ChapterText?> _loadChapter(String bookId, int n) async {
    final b = await book(bookId);
    final meta = b?.chapter(n);
    if (b == null || meta == null) return null;
    final raw = await _timingText(b, meta.timingFile);
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return ChapterText(meta, [
      for (final s in json['segments'] as List)
        Segment.fromJson(s as Map<String, dynamic>),
    ]);
  }

  /// Gurudaari's bundled file first (no download), then Storage, then the
  /// copy saved the last time it downloaded.
  Future<String> _timingText(Audiobook b, String file) async {
    if (b.id == gurudaariId) {
      try {
        return await _bundle.loadString('$_folder/$file');
      } catch (_) {}
    }
    final fetch = _fetch;
    if (fetch == null) {
      throw StateError('No timing file for ${b.id}/$file');
    }
    final key = timingKey(b.id, file);
    try {
      final text = await fetch(Uri.parse(audiobookAudioUrl(b.id, file)));
      jsonDecode(text); // only keep a file that reads
      await (await _prefs()).setString(key, text);
      return text;
    } catch (_) {
      final saved = (await _prefs()).getString(key);
      if (saved != null) return saved;
      rethrow;
    }
  }
}
