// Where the listener stopped in each audiobook chapter, and the rules built on it.
// Ported from the website's `progress.js` and the resume logic in `AudiobookPages.jsx`.
//
// Shape (as on the website): { bookId: { last: chapterNumber, '<chapter>': seconds } }.
import 'dart:convert';

import 'package:arjun_guruji/features/Audiobooks/domain/audiobook.dart';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

/// A chapter counts as heard once it is (nearly) finished.
const double heardFraction = 0.97;

/// Seconds from the end that count as finished when saving.
const double endSlack = 3;

bool isHeard(double position, double duration) =>
    duration > 0 && position >= duration * heardFraction;

/// Where a chapter should start: its saved place, or the beginning once it has been heard.
double resumeAt(AudiobookChapter chapter, double saved) =>
    isHeard(saved, chapter.duration) ? 0 : saved;

/// Where the listener is in a book.
class ResumePoint {
  final AudiobookChapter chapter;
  final double position;
  const ResumePoint(this.chapter, this.position);
}

/// A book's saved places. Immutable.
class BookProgress {
  /// The chapter last played, or null.
  final int? last;

  /// Seconds per chapter number.
  final Map<int, int> positions;

  const BookProgress({this.last, this.positions = const {}});

  static const empty = BookProgress();

  double of(int n) => (positions[n] ?? 0).toDouble();

  /// Where to carry on: the last chapter at its place, or, if that chapter is finished,
  /// the one after it from 0:00. Null with no history, or after the last chapter.
  ResumePoint? resume(Audiobook book) {
    final l = last;
    if (l == null) return null;
    final k = book.indexOf(l);
    if (k < 0) return null;
    final chapter = book.chapters[k];
    final position = of(l);
    if (isHeard(position, chapter.duration)) {
      if (k + 1 >= book.chapters.length) return null;
      return ResumePoint(book.chapters[k + 1], 0);
    }
    return ResumePoint(chapter, position);
  }

  /// Fraction of the whole book heard, from each chapter's saved place.
  double fraction(Audiobook book) {
    final total = book.totalSeconds;
    if (total <= 0) return 0;
    final heard = book.chapters
        .fold<double>(0, (s, c) => s + of(c.n).clamp(0, c.duration));
    return (heard / total).clamp(0.0, 1.0);
  }

  /// This chapter's heard fraction, 0 to 1, for its ring.
  double chapterFraction(AudiobookChapter c) =>
      c.duration <= 0 ? 0 : (of(c.n) / c.duration).clamp(0.0, 1.0);

  BookProgress saved(int n, double seconds) => BookProgress(
        last: n,
        positions: {...positions, n: seconds.floor()},
      );
}

/// The listener's places in all books, kept in the app's settings box.
/// Listeners (the shelf, the chapter list) are told when something is saved.
class AudiobookProgressStore extends ChangeNotifier {
  static const String key = 'audiobook_progress';

  final Box? _box;
  Map<String, BookProgress>? _cache;

  AudiobookProgressStore(this._box);

  Map<String, BookProgress> get _all => _cache ??= _read();

  Map<String, BookProgress> _read() {
    try {
      final raw = _box?.get(key);
      if (raw is! String) return {};
      final json = jsonDecode(raw);
      if (json is! Map) return {};
      final out = <String, BookProgress>{};
      json.forEach((bookId, value) {
        if (value is! Map) return;
        final positions = <int, int>{};
        int? last;
        value.forEach((k, v) {
          if (v is! num) return;
          if (k == 'last') {
            last = v.toInt();
          } else {
            final n = int.tryParse('$k');
            if (n != null) positions[n] = v.toInt();
          }
        });
        out['$bookId'] = BookProgress(last: last, positions: positions);
      });
      return out;
    } catch (_) {
      return {};
    }
  }

  BookProgress of(String bookId) => _all[bookId] ?? BookProgress.empty;

  void save(String bookId, int n, double seconds) {
    final all = _all;
    all[bookId] = of(bookId).saved(n, seconds);
    try {
      _box?.put(
          key,
          jsonEncode({
            for (final e in all.entries)
              e.key: {
                if (e.value.last != null) 'last': e.value.last,
                for (final p in e.value.positions.entries) '${p.key}': p.value,
              },
          }));
    } catch (_) {
      // Not being able to remember a place must never stop the audio.
    }
    notifyListeners();
  }
}
