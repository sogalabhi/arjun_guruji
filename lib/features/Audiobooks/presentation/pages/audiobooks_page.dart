import 'package:arjun_guruji/core/widgets/brand_colors.dart';
import 'package:arjun_guruji/features/Audiobooks/data/audiobook_catalog.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/audiobook.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/audiobook_progress.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/audiobook_nav.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/widgets/audiobook_scaffold.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/widgets/audiobook_cover.dart';
import 'package:flutter/material.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

/// The audiobook shelf (`/audiobooks`): each book with its length, how much of it has
/// been heard, and where to carry on.
class AudiobooksPage extends StatefulWidget {
  final AudiobookCatalog? catalog;
  final AudiobookProgressStore? store;
  const AudiobooksPage({super.key, this.catalog, this.store});

  @override
  State<AudiobooksPage> createState() => _AudiobooksPageState();
}

class _AudiobooksPageState extends State<AudiobooksPage> {
  late final AudiobookDeps _deps =
      AudiobookDeps(catalog: widget.catalog, store: widget.store);
  late Future<List<Audiobook>> _books = _deps.catalog.books();

  @override
  Widget build(BuildContext context) {
    return AudiobookScaffold(
      title: context.tr('nav.audiobooks'),
      child: FutureBuilder<List<Audiobook>>(
        future: _books,
        builder: (context, snap) {
          if (snap.hasError) {
            return AudiobookMessage(
              text: context.tr('ab.openBooksError'),
              onRetry: () => setState(() => _books = _deps.catalog.books()),
            );
          }
          final books = snap.data;
          if (books == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return AnimatedBuilder(
            animation: _deps.store,
            builder: (context, _) => ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    context.tr('ab.intro'),
                    style: const TextStyle(color: Colors.white, fontSize: 17),
                  ),
                ),
                for (final book in books)
                  _BookCard(
                      book: book,
                      progress: _deps.store.of(book.id),
                      deps: _deps),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _BookCard extends StatelessWidget {
  final Audiobook book;
  final BookProgress progress;
  final AudiobookDeps deps;
  const _BookCard(
      {required this.book, required this.progress, required this.deps});

  @override
  Widget build(BuildContext context) {
    final resume = progress.resume(book);
    final fraction = progress.fraction(book);
    final tr = context.tr;
    final label = resume == null
        ? tr('ab.start')
        : tr('ab.continueAt', {'n': resume.chapter.n, 'at': _clock(resume.position)});
    return Semantics(
      button: true,
      label: tr('ab.cardSr', {
        'title': book.title,
        'count': book.chapters.length,
        'length': lengthLabel(book.totalLength, tr),
        'label': label,
      }),
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => openAudiobook(context, book.id, deps: deps),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      Text(book.title,
                          style: const TextStyle(
                              fontFamily: 'notosanskannada',
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold)),
                      Text(book.subtitle,
                          style: const TextStyle(
                              fontFamily: 'notosanskannada',
                              color: Colors.white70,
                              fontSize: 16)),
                      const SizedBox(height: 4),
                      Text(
                        tr('ab.chapterCount', {'n': book.chapters.length, 'length': lengthLabel(book.totalLength, tr)}),
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 14),
                      ),
                      const Spacer(),
                      if (resume != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: fraction < 0.02 ? 0.02 : fraction,
                              minHeight: 6,
                              color: Brand.yellow,
                              backgroundColor: Colors.white24,
                            ),
                          ),
                        ),
                      Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: Brand.yellow,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.play_arrow_rounded,
                                color: Brand.navy),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(label,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: Brand.navy,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _clock(double seconds) => _fmt(Duration(seconds: seconds.floor()));

String _fmt(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes % 60;
  final s = (d.inSeconds % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$s' : '$m:$s';
}
