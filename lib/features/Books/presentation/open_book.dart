import 'package:arjun_guruji/core/reader/reader_page.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/book_links.dart';
import 'package:arjun_guruji/features/Books/domain/entity/book.dart';
import 'package:arjun_guruji/features/Books/presentation/pages/pdf_view_page.dart';
import 'package:flutter/material.dart';

/// Opens a book the way the Books list does: chapter books and HTML books in
/// the reader, anything else as a PDF. The Gurudaari book also gets its
/// audiobook card and "Listen to this chapter" links.
void openBook(BuildContext context, Book book) {
  final Widget page;
  final withAudio = audiobookReaderFor(book);
  if (withAudio != null) {
    page = withAudio;
  } else if (book.bookType == 'chapters' && book.chapters != null) {
    // Each chapter is a section of one reader, so chapter books get the same
    // contents screen.
    final chapters = [
      for (final c in book.chapters!)
        (
          name: c['chapterName'] as String? ?? '',
          content: c['content'] as String? ?? '',
        ),
    ];
    page = ReaderPage(
      kind: 'book',
      title: book.title,
      chapterName: chapters.length == 1 ? chapters.single.name : null,
      content: chapters.length == 1 ? chapters.single.content : '',
      chapters: chapters.length > 1 ? chapters : null,
    );
  } else if (book.bookType == 'html' && book.htmlContent != null) {
    page = ReaderPage(kind: 'book', title: book.title, content: book.htmlContent!);
  } else {
    page = PDFViewerPage(book: book);
  }
  Navigator.push(context, MaterialPageRoute(builder: (_) => page));
}
