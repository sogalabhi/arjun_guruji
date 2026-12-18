import 'package:arjun_guruji/features/Audiobooks/presentation/pages/audiobook_page.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/pages/audiobooks_page.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/pages/listen_page.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/widgets/audiobook_scaffold.dart';
import 'package:flutter/material.dart';

/// Opens one chapter's read-along screen. [seconds] opens it at that moment (`?t=`).
/// [deps] is only for tests; the app uses its service locator.
Future<void> openListen(BuildContext context, String bookId, int chapter,
    {double? seconds, AudiobookDeps? deps}) {
  return Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => ListenPage(
      bookId: bookId,
      chapter: chapter,
      startSeconds: seconds,
      catalog: deps?.catalog,
      store: deps?.store,
      onRead: openWrittenBook,
    ),
  ));
}

Future<void> openAudiobook(BuildContext context, String bookId,
    {AudiobookDeps? deps}) {
  return Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => AudiobookPage(
        bookId: bookId, catalog: deps?.catalog, store: deps?.store),
  ));
}

Future<void> openAudiobooksShelf(BuildContext context) => Navigator.of(context)
    .push(MaterialPageRoute<void>(builder: (_) => const AudiobooksPage()));

/// "Read this chapter without audio": opens the written book.
void openWrittenBook(BuildContext context, int audioChapter) {
  // Filled in with the Books integration.
}
