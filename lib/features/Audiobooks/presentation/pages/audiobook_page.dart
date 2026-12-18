import 'package:arjun_guruji/core/widgets/brand_colors.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/queue_rules.dart'
    show formatTime;
import 'package:arjun_guruji/features/Audiobooks/data/audiobook_catalog.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/audiobook.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/audiobook_progress.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/audiobook_nav.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/widgets/audiobook_scaffold.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/widgets/ring.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/widgets/audiobook_cover.dart';
import 'package:flutter/material.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

/// One audiobook (`/audiobooks/<bookId>`): cover, Continue, and every chapter with
/// a ring that fills as it is heard.
class AudiobookPage extends StatefulWidget {
  final String bookId;
  final AudiobookCatalog? catalog;
  final AudiobookProgressStore? store;
  const AudiobookPage(
      {super.key, required this.bookId, this.catalog, this.store});

  @override
  State<AudiobookPage> createState() => _AudiobookPageState();
}

class _AudiobookPageState extends State<AudiobookPage> {
  late final AudiobookDeps _deps =
      AudiobookDeps(catalog: widget.catalog, store: widget.store);
  late Future<Audiobook?> _book = _deps.catalog.book(widget.bookId);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Audiobook?>(
      future: _book,
      builder: (context, snap) {
        final book = snap.data;
        final title = book?.title ?? context.tr('nav.audiobooks');
        Widget body;
        if (snap.hasError) {
          body = AudiobookMessage(
            text: context.tr('ab.openBookError'),
            onRetry: () =>
                setState(() => _book = _deps.catalog.book(widget.bookId)),
          );
        } else if (snap.connectionState != ConnectionState.done) {
          body = const Center(child: CircularProgressIndicator());
        } else if (book == null) {
          body = AudiobookMessage(text: context.tr('ab.notFound'));
        } else {
          body = AnimatedBuilder(
            animation: _deps.store,
            builder: (context, _) => _BookBody(
                book: book, progress: _deps.store.of(book.id), deps: _deps),
          );
        }
        return AudiobookScaffold(title: title, child: body);
      },
    );
  }
}

class _BookBody extends StatelessWidget {
  final Audiobook book;
  final BookProgress progress;
  final AudiobookDeps deps;
  const _BookBody(
      {required this.book, required this.progress, required this.deps});

  @override
  Widget build(BuildContext context) {
    final resume = progress.resume(book);
    final first = book.chapters.first;
    final target = resume?.chapter ?? first;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AudiobookCover(book: book, width: 100, height: 150),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr('ab.label').toUpperCase(),
                      style: TextStyle(
                          color: Brand.yellow,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          letterSpacing: context.tr.isKannada ? 0 : 1.4)),
                  Text(book.title,
                      style: const TextStyle(
                          fontFamily: 'notosanskannada',
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold)),
                  Text(book.subtitle,
                      style: const TextStyle(
                          fontFamily: 'notosanskannada',
                          color: Colors.white70,
                          fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(
                    context.tr('ab.chapterCount', {'n': book.chapters.length, 'length': lengthLabel(book.totalLength, context.tr)}),
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Semantics(
          button: true,
          child: Material(
            color: Brand.yellow,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => openListen(context, book.id, target.n, deps: deps),
              child: Container(
                constraints: const BoxConstraints(minHeight: 64),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 22,
                      backgroundColor: Brand.navy,
                      child: Icon(Icons.play_arrow_rounded,
                          color: Brand.yellow, size: 28),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              resume == null
                                  ? context.tr('ab.start')
                                  : context.tr('ab.continue'),
                              style: const TextStyle(
                                  color: Brand.navy,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold)),
                          Text(
                            resume == null
                                ? first.title
                                : context.tr('ab.chapterLeft', {
                                    'n': target.n,
                                    'time': formatTime(Duration(seconds: (target.duration - resume.position).round())),
                                  }),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontFamily: 'notosanskannada',
                                color: Brand.navy,
                                fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 8),
          child: Text(context.tr('ab.chapters').toUpperCase(),
              style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: context.tr.isKannada ? 0 : 1.4)),
        ),
        for (final c in book.chapters)
          _ChapterRow(
            book: book,
            chapter: c,
            progress: progress,
            current: resume?.chapter.n == c.n,
            deps: deps,
          ),
      ],
    );
  }
}

class _ChapterRow extends StatelessWidget {
  final Audiobook book;
  final AudiobookChapter chapter;
  final BookProgress progress;
  final bool current;
  final AudiobookDeps deps;
  const _ChapterRow(
      {required this.deps,
      required this.book,
      required this.chapter,
      required this.progress,
      required this.current});

  @override
  Widget build(BuildContext context) {
    final pos = progress.of(chapter.n);
    final heard = isHeard(pos, chapter.duration);
    final tr = context.tr;
    final status = heard
        ? tr('ab.heard')
        : pos > 0
            ? tr('ab.left', {'time': formatTime(Duration(seconds: (chapter.duration - pos).round()))})
            : formatTime(chapter.length);
    return Semantics(
      button: true,
      label: tr('ab.rowSr', {'n': chapter.n, 'title': chapter.title, 'status': status}),
      excludeSemantics: true,
      child: InkWell(
        onTap: () => openListen(context, book.id, chapter.n, deps: deps),
        child: Container(
          constraints: const BoxConstraints(minHeight: 68),
          decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Colors.white12))),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Row(
            children: [
              ChapterRing(
                  fraction: progress.chapterFraction(chapter),
                  number: chapter.n,
                  current: current),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(chapter.title,
                        style: TextStyle(
                            fontFamily: 'notosanskannada',
                            color: current ? Brand.yellow : Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w600)),
                    Text(status,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 14)),
                  ],
                ),
              ),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: current ? Brand.yellow : null,
                  border: current ? null : Border.all(color: Colors.white38),
                ),
                child: Icon(Icons.play_arrow_rounded,
                    color: current ? Brand.navy : Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
