import 'dart:async';

import 'package:arjun_guruji/core/reader/reader_page.dart';
import 'package:arjun_guruji/core/usecases/usecase.dart';
import 'package:arjun_guruji/features/Books/domain/usecases/books_usecase.dart';
import 'package:arjun_guruji/injection_container.dart';
import 'package:arjun_guruji/core/reader/reading_palette.dart';
import 'package:arjun_guruji/core/widgets/brand_colors.dart';
import 'package:arjun_guruji/features/Audiobooks/data/audiobook_catalog.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/audiobook.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/audiobook_nav.dart';
import 'package:arjun_guruji/features/Books/domain/entity/book.dart';
import 'package:flutter/material.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

/// The reader for [book] when it is the written copy of an audiobook, with the
/// audiobook links added: a card on its contents screen and a "Listen to this
/// chapter" link at the end of each chapter. Null for any other book (and for a
/// PDF), which opens as before.
ReaderPage? audiobookReaderFor(Book book,
    {int? openAtSection, AudiobookCatalog? catalog}) {
  final audiobook = (catalog ?? AudiobookCatalog.instance)
      .forWrittenBook(title: book.title, imageUrl: book.imageUrl);
  if (audiobook == null) return null;
  Widget footer(BuildContext context, int number, ReadingPalette p) =>
      ListenToChapterLink(bookChapter: number, palette: p, audiobook: audiobook);
  final lead = AudiobookCard(bookId: audiobook.id);
  if (book.bookType == 'chapters' && book.chapters != null) {
    final chapters = [
      for (final c in book.chapters!)
        (
          name: c['chapterName'] as String? ?? '',
          content: c['content'] as String? ?? ''
        ),
    ];
    return ReaderPage(
      kind: 'book',
      title: book.title,
      chapterName: chapters.length == 1 ? chapters.single.name : null,
      content: chapters.length == 1 ? chapters.single.content : '',
      chapters: chapters.length > 1 ? chapters : null,
      openAtSection: openAtSection,
      sectionFooter: footer,
      contentsLead: lead,
    );
  }
  if (book.bookType == 'html' && book.htmlContent != null) {
    return ReaderPage(
      kind: 'book',
      title: book.title,
      content: book.htmlContent!,
      openAtSection: openAtSection,
      sectionFooter: footer,
      contentsLead: lead,
    );
  }
  return null;
}

/// "Listen to this chapter" at the end of a chapter of the written book.
class ListenToChapterLink extends StatelessWidget {
  final int bookChapter;
  final ReadingPalette palette;
  final Audiobook audiobook;
  const ListenToChapterLink(
      {super.key,
      required this.bookChapter,
      required this.palette,
      this.audiobook = AudiobookCatalog.gurudaari});

  @override
  Widget build(BuildContext context) {
    final audio = audiobook.audioChapterFor(bookChapter);
    // Some audio chapters have no written chapter, and the book may have more sections.
    if (audiobook.bookChapterFor(audio) == null || audio < 0) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => openListen(context, audiobook.id, audio),
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              border: Border.all(color: palette.buttonEdge),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(Icons.headphones_rounded,
                    color: palette.accentLine, size: 26),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(context.tr('ab.listenChapter'),
                      style: TextStyle(
                          color: palette.ink,
                          fontSize: 17,
                          fontWeight: FontWeight.w600)),
                ),
                Icon(Icons.chevron_right, color: palette.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Audiobook · 3 h 30 min · text follows the voice" on the book's contents screen.
class AudiobookCard extends StatelessWidget {
  final String bookId;
  const AudiobookCard({super.key, this.bookId = AudiobookCatalog.gurudaariId});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Audiobook?>(
      future: AudiobookCatalog.instance
          .book(bookId)
          .then<Audiobook?>((b) => b, onError: (_) => null),
      builder: (context, snap) {
        final book = snap.data;
        final tr = context.tr;
        final sub = book == null
            ? tr('books.listenSubNoLength')
            : tr('books.listenSub', {'length': lengthLabel(book.totalLength, tr)});
        return Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => openAudiobook(context, bookId),
            child: Container(
              constraints: const BoxConstraints(minHeight: 64),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white38),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 22,
                    backgroundColor: Brand.yellow,
                    child: Icon(Icons.headphones_rounded, color: Brand.navy),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr('books.listen'),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w600)),
                        Text(sub,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 14)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: Colors.white70),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// "Read this chapter without audio": opens audiobook [bookId]'s written book at
/// the chapter that goes with audio chapter [audioChapter].
Future<void> openWrittenBook(
    BuildContext context, String bookId, int audioChapter) async {
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  final failedText = context.tr('books.openError');
  Book? found;
  Audiobook? audiobook;
  try {
    audiobook = await AudiobookCatalog.instance.book(bookId);
    final result = await sl<FetchBooksUseCase>()(NoParams());
    final books = result.fold((_) => <Book>[], (list) => list);
    for (final b in books) {
      if (audiobook != null &&
          audiobook.isWrittenBook(title: b.title, imageUrl: b.imageUrl)) {
        found = b;
      }
    }
  } catch (_) {}
  final page = found == null || audiobook == null
      ? null
      : audiobookReaderFor(found,
          openAtSection: audiobook.bookChapterFor(audioChapter));
  if (page == null) {
    messenger?.showSnackBar(SnackBar(
      content: Text(failedText, style: const TextStyle(fontSize: 16)),
    ));
    return;
  }
  if (navigator.mounted) {
    unawaited(navigator.push(MaterialPageRoute<void>(builder: (_) => page)));
  }
}
