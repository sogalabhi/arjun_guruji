import 'dart:convert';

import 'package:arjun_guruji/features/Audiobooks/domain/audiobook.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/segments.dart';
import 'package:flutter/services.dart';

/// A chapter's text with its timings.
class ChapterText {
  final AudiobookChapter chapter;
  final List<Segment> segments;
  const ChapterText(this.chapter, this.segments);
}

/// Reads the bundled chapter list and timing files (`assets/audiobooks/`).
class AudiobookCatalog {
  final AssetBundle _bundle;
  final String _folder;

  AudiobookCatalog(
      {AssetBundle? bundle, String folder = 'assets/audiobooks/gurudaari'})
      : _bundle = bundle ?? rootBundle,
        _folder = folder;

  /// The app's catalogue. Tests can build their own.
  static final AudiobookCatalog instance = AudiobookCatalog();

  Future<List<Audiobook>>? _books;
  final Map<String, ChapterText> _chapters = {};

  static const String gurudaariId = 'gurudaari';
  static const String gurudaariSubtitle = 'ಶ್ರೀ ಅರ್ಜುನ ಗುರೂಜಿಯವರ ಚರಿತ್ರೆ';

  /// Every audiobook (today only Gurudaari). The result is cached.
  Future<List<Audiobook>> books() => _books ??= _loadBooks();

  Future<Audiobook?> book(String id) async {
    for (final b in await books()) {
      if (b.id == id) return b;
    }
    return null;
  }

  Future<List<Audiobook>> _loadBooks() async {
    try {
      final raw = await _bundle.loadString('$_folder/index.json');
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final chapters = [
        for (final c in json['chapters'] as List)
          AudiobookChapter(
            n: (c['chapter'] as num).toInt(),
            title: c['title'] as String,
            duration: (c['duration'] as num).toDouble(),
            audioFile: c['audio'] as String,
            timingFile: c['timestamps'] as String,
          ),
      ];
      return [
        Audiobook(
          id: gurudaariId,
          title: json['book'] as String,
          subtitle: gurudaariSubtitle,
          chapters: chapters,
        ),
      ];
    } catch (_) {
      _books = null; // let the next call try again
      rethrow;
    }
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
    if (meta == null) return null;
    final raw = await _bundle.loadString('$_folder/${meta.timingFile}');
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return ChapterText(meta, [
      for (final s in json['segments'] as List)
        Segment.fromJson(s as Map<String, dynamic>),
    ]);
  }
}
