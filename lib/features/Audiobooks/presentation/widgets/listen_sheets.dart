import 'package:arjun_guruji/core/reader/reading_palette.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/queue_rules.dart'
    show formatTime;
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_bloc.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_event.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/audiobook.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/audiobook_progress.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/sleep_timer.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/widgets/ring.dart';
import 'package:flutter/material.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

Future<void> _sheet(BuildContext context, ReadingPalette p, String title,
    String? subtitle, Widget Function(BuildContext) body) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: p.background,
    constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.82, maxWidth: 680),
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 5,
            margin: const EdgeInsets.only(top: 8, bottom: 6),
            decoration: BoxDecoration(
                color: p.line, borderRadius: BorderRadius.circular(3)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          color: p.ink,
                          fontSize: 20,
                          fontWeight: FontWeight.w700)),
                  if (subtitle != null)
                    Text(subtitle,
                        style: TextStyle(color: p.muted, fontSize: 14)),
                ],
              ),
            ),
          ),
          Divider(height: 1, color: p.line),
          Flexible(child: body(context)),
        ],
      ),
    ),
  );
}

/// The sleep timer sheet: 5 to 60 minutes or the end of this chapter.
Future<void> showSleepSheet(
    BuildContext context, ReadingPalette p, GlobalAudioPlayerBloc bloc) {
  final tr = context.tr;
  return _sheet(context, p, tr('ab.sleepTimer'), tr('ab.sleepSubtitle'),
      (sheetContext) {
    void pick(SetSleepTimer e) {
      bloc.add(e);
      Navigator.of(sheetContext).pop();
    }

    final sleep = bloc.state.sleep;
    Widget option(String label, SetSleepTimer event, {bool active = false}) =>
        InkWell(
          onTap: () => pick(event),
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: p.line))),
            child: Row(
              children: [
                Expanded(
                  child: Text(label,
                      style: TextStyle(
                          color: active ? p.accentLine : p.ink,
                          fontSize: 18,
                          fontWeight:
                              active ? FontWeight.w600 : FontWeight.w400)),
                ),
                if (active) Icon(Icons.check_rounded, color: p.accentLine),
              ],
            ),
          ),
        );
    return ListView(
      shrinkWrap: true,
      children: [
        for (final m in sleepMinutes)
          option(tr('ab.minutesOption', {'m': m}), SetSleepTimer(minutes: m)),
        option(tr('ab.endOfChapter'), const SetSleepTimer(endOfChapter: true),
            active: sleep?.isEndOfChapter ?? false),
        if (sleep != null)
          option(tr('ab.turnOffSleep'), const SetSleepTimer.off()),
      ],
    );
  });
}

/// Every chapter, with its ring and where you are.
Future<void> showChapterSheet(
    BuildContext context,
    ReadingPalette p,
    Audiobook book,
    int current,
    AudiobookProgressStore store,
    ValueChanged<int> onPick) {
  const rowHeight = 68.0;
  final at = book.indexOf(current);
  final tr = context.tr;
  return _sheet(context, p, tr('ab.chapters'),
      tr('ab.subtitle', {'book': book.title, 'n': book.chapters.length}), (sheetContext) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final progress = store.of(book.id);
        return ListView.builder(
          controller: ScrollController(
              initialScrollOffset:
                  ((at - 2) * rowHeight).clamp(0.0, double.infinity)),
          itemExtent: rowHeight,
          itemCount: book.chapters.length,
          itemBuilder: (context, k) {
            final c = book.chapters[k];
            final isCurrent = c.n == current;
            final pos = progress.of(c.n);
            final status = isCurrent
                ? tr('ab.thisChapter')
                : isHeard(pos, c.duration)
                    ? tr('ab.heard')
                    : pos > 0
                        ? tr('ab.left', {'time': formatTime(Duration(seconds: (c.duration - pos).round()))})
                        : formatTime(c.length);
            return Semantics(
              button: true,
              selected: isCurrent,
              label: tr('ab.rowSr', {'n': c.n, 'title': c.title, 'status': status}),
              excludeSemantics: true,
              child: InkWell(
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  if (!isCurrent) onPick(c.n);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      ChapterRing(
                          fraction: progress.chapterFraction(c),
                          number: c.n,
                          current: isCurrent,
                          track: p.line,
                          fill: p.accent,
                          textColor: p.ink),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontFamily: 'notosanskannada',
                                    color: isCurrent ? p.accentLine : p.ink,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600)),
                            Text(status,
                                style: TextStyle(color: p.muted, fontSize: 14)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  });
}
