import 'package:arjun_guruji/core/motion/motion.dart';
import 'package:arjun_guruji/features/EventManagement/domain/entity/events.dart';
import 'package:arjun_guruji/features/EventManagement/domain/services/event_format.dart';
import 'package:arjun_guruji/features/EventManagement/domain/services/event_schedule.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/pages/event_details_page.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/pages/series_page.dart';
import 'package:arjun_guruji/features/Gallery/presentation/pages/full_page_viewer_page.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

/// Brand colours used by the Events screens.
const Color eventTile = Color(0xFFFFD146);
const Color eventNavy = Color(0xFF010036);

/// Kannada-capable font for programme titles and descriptions.
const String eventTitleFont = 'notosanskannada';

const Color _white80 = Color(0xCCFFFFFF);
const Color _white70 = Color(0xB3FFFFFF);
const Color _blockFill = Color(0x1AFFFFFF);
const Color _divider = Color(0x26FFFFFF);

/// Opens programme and series pages. Holds the one loaded list so the pages
/// it opens never fetch again.
class EventNav {
  final List<EventEntity> events;
  final DateTime now;
  const EventNav({required this.events, required this.now});

  void openEvent(BuildContext context, EventEntity event) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => EventDetailsPage(event: event, events: events, now: now),
    ));
  }

  void openSeries(BuildContext context, EventSeries series) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => SeriesPage(series: series, events: events, now: now),
    ));
  }
}

/// Section heading: small yellow capitals.
class EventSectionTitle extends StatelessWidget {
  final String text;
  final EdgeInsets padding;
  const EventSectionTitle(this.text,
      {super.key, this.padding = const EdgeInsets.only(top: 28, bottom: 4)});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Semantics(
        header: true,
        child: Text(
          text.toUpperCase(),
          style: const TextStyle(
            color: eventTile,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.8,
          ),
        ),
      ),
    );
  }
}

/// A list of rows with thin dividers between them.
class EventRowList extends StatelessWidget {
  final List<Widget> children;
  const EventRowList({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const Divider(height: 1, thickness: 1, color: _divider),
          children[i],
        ],
      ],
    );
  }
}

/// The shared row: lead block, title, meta line and a chevron. At least 64 dp
/// tall, so an easy tap target.
class EventRowTile extends StatelessWidget {
  final VoidCallback onTap;
  final Widget lead;
  final String title;
  final String meta;
  final Widget? badge;

  const EventRowTile({
    super.key,
    required this.onTap,
    required this.lead,
    required this.title,
    this.meta = '',
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                lead,
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (badge != null) badge!,
                      Text(
                        title,
                        style: const TextStyle(
                          fontFamily: eventTitleFont,
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                        ),
                      ),
                      if (meta.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            meta,
                            style: const TextStyle(color: _white80, fontSize: 16),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right, color: _white70, size: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Weekday / day / month block.
class EventDateBlock extends StatelessWidget {
  final int ms;
  const EventDateBlock({super.key, required this.ms});

  @override
  Widget build(BuildContext context) {
    const small = TextStyle(color: _white80, fontSize: 14, height: 1.2);
    return ExcludeSemantics(
      child: Container(
        width: 58,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: _blockFill,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(weekdayShort(ms, context.tr).toUpperCase(), style: small),
            Text(
              dayNumber(ms),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w600,
                height: 1.2,
              ),
            ),
            Text(monthShort(ms, context.tr).toUpperCase(), style: small),
          ],
        ),
      ),
    );
  }
}

/// A block with one to two short lines of text ("6:00 / PM", "ALL / DAY", "THU").
class EventTextBlock extends StatelessWidget {
  final List<String> lines;
  const EventTextBlock(this.lines, {super.key});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 58,
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 3),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _blockFill,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final line in lines)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  line.toUpperCase(),
                  maxLines: 1,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String text;
  final bool dot;
  const _Badge(this.text, {this.dot = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot)
            Container(
              width: 9,
              height: 9,
              margin: const EdgeInsets.only(right: 6),
              decoration: const BoxDecoration(color: eventTile, shape: BoxShape.circle),
            ),
          Flexible(
            child: Text(
              text,
              style: const TextStyle(
                color: eventTile,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// How an [EventRow] leads: with the date, with the time (for a chosen day),
/// or with the date plus a photo count (past programmes).
enum EventRowMode { date, time, past }

/// One programme.
class EventRow extends StatelessWidget {
  final EventEntity event;
  final EventRowMode mode;
  final bool weekly;
  final bool live;
  final EventNav nav;

  const EventRow({
    super.key,
    required this.event,
    required this.nav,
    this.mode = EventRowMode.date,
    this.weekly = false,
    this.live = false,
  });

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final when = whenText(event, tr);
    final photos = mode == EventRowMode.past ? event.photos.length : 0;
    // A weekly programme's dates bound its schedule; they are not a span to show.
    final multiDay = !weekly && istDay(event.startMs) != istDay(event.endMs);
    // On a day's list the lead block already says the time, so only a
    // multi-day span is repeated.
    final meta = [
      if (!weekly && (mode != EventRowMode.time || multiDay)) when,
      venueName(event),
      if (photos > 0) tr.plural('events.photoCount', photos),
    ].where((part) => part.isNotEmpty).join(' · ');

    final Widget lead;
    if (mode == EventRowMode.time) {
      lead = EventTextBlock(weekly
          ? [tr('events.weekly')]
          : event.isDateOnly || multiDay
              ? tr('events.allDay').split(' ')
              : formatTime(event.startMs, tr).split(' '));
    } else {
      lead = EventDateBlock(ms: event.startMs);
    }
    final badge = event.isCancelled
        ? _Badge(tr('events.cancelled'))
        : live
            ? _Badge(tr('events.happeningNow'), dot: true)
            : null;
    return EventRowTile(
      onTap: () => nav.openEvent(context, event),
      lead: lead,
      title: event.name,
      meta: meta,
      badge: badge,
    );
  }
}

/// A weekly programme: weekday block, then "Today", "Tomorrow" or
/// "Next: 21 Dec", and the venue.
class WeeklyRow extends StatelessWidget {
  final EventEntity event;
  final DateTime next;
  final DateTime now;
  final EventNav nav;
  const WeeklyRow({
    super.key,
    required this.event,
    required this.next,
    required this.now,
    required this.nav,
  });

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final nextMs = next.millisecondsSinceEpoch;
    final days = istDay(nextMs) - istDay(now.millisecondsSinceEpoch);
    final when = days == 0
        ? tr('common.today')
        : days == 1
            ? tr('common.tomorrow')
            : tr('events.next', {'date': dayMonth(nextMs, tr)});
    return EventRowTile(
      onTap: () => nav.openEvent(context, event),
      lead: EventTextBlock([weekdayShort(nextMs, tr)]),
      title: event.name,
      meta: [when, venueName(event)].where((p) => p.isNotEmpty).join(' · '),
    );
  }
}

/// A festival or multi-day series as one entry.
class SeriesRow extends StatelessWidget {
  final EventSeries series;
  final DateTime now;
  final bool past;
  final EventNav nav;
  const SeriesRow({
    super.key,
    required this.series,
    required this.now,
    required this.nav,
    this.past = false,
  });

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final started =
        istDay(series.startMs) <= istDay(now.millisecondsSinceEpoch);
    final meta = [
      formatRange(series.startMs, series.endMs, tr),
      tr.plural('events.programmeCount', series.events.length),
      if (past && series.photos.isNotEmpty) tr.plural('events.photoCount', series.photos.length),
    ].join(' · ');
    return EventRowTile(
      onTap: () => nav.openSeries(context, series),
      lead: series.imageUrl.isNotEmpty
          ? ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: EventImage(url: series.imageUrl, width: 58, height: 58, cacheWidth: 180),
              ),
            )
          : EventDateBlock(ms: series.startMs),
      title: series.name,
      meta: meta,
      badge: !past && started ? _Badge(tr('events.underWay')) : null,
    );
  }
}

/// A network image with a quiet placeholder and error state.
class EventImage extends StatelessWidget {
  final String url;
  final double? width;
  final double? height;

  /// Decode width in pixels, to keep thumbnails small in memory.
  final int? cacheWidth;
  /// How the picture fills its box; [BoxFit.fitWidth] with no [height] shows
  /// the whole picture at its own shape.
  final BoxFit fit;
  const EventImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.cacheWidth,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: width,
      height: height ?? (fit == BoxFit.fitWidth ? 260 : null),
      color: _blockFill,
      alignment: Alignment.center,
      child: const Icon(Icons.image_outlined, color: _white70),
    );
    return CachedNetworkImage(
      imageUrl: url,
      width: width,
      height: height,
      fit: fit,
      memCacheWidth: cacheWidth,
      fadeInDuration: Motion.duration(context, const Duration(milliseconds: 200)),
      placeholder: (_, __) => box,
      errorWidget: (_, __, ___) => box,
    );
  }
}

/// Grid of square photos, three across on phones, built lazily (a festival can have
/// a hundred); a tap opens the full-screen viewer.
class SliverEventPhotoGrid extends StatelessWidget {
  final List<String> photos;
  final String label;
  const SliverEventPhotoGrid({super.key, required this.photos, required this.label});

  @override
  Widget build(BuildContext context) {
    return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: MediaQuery.of(context).size.width > 600 ? 5 : 3,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
      ),
      delegate: SliverChildBuilderDelegate(
        childCount: photos.length,
        (context, index) => Semantics(
          button: true,
          label: context.tr('events.photoGridSr', {'label': label, 'i': index + 1, 'n': photos.length}),
          onTap: () => openEventPhotos(context, photos, index),
          excludeSemantics: true,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: () => openEventPhotos(context, photos, index),
              child: EventImage(url: photos[index], cacheWidth: 500),
            ),
          ),
        ),
      ),
    );
  }
}

void openEventPhotos(BuildContext context, List<String> photos, int index) {
  Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => FullScreenImageViewer(imageUrls: photos, initialIndex: index),
  ));
}

/// Loading placeholder: grey rows. Still (no shimmer) when the phone asks to
/// reduce motion.
class EventsSkeleton extends StatelessWidget {
  final int rows;
  const EventsSkeleton({super.key, this.rows = 6});

  @override
  Widget build(BuildContext context) {
    Widget bar(double width, double height) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
          ),
        );
    final list = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < rows; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [bar(double.infinity, 18), const SizedBox(height: 8), bar(140, 14)],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
    return Semantics(
      label: context.tr('events.loadingSr'),
      child: ExcludeSemantics(
        child: Motion.reduced(context)
            ? Opacity(opacity: 0.12, child: list)
            : Shimmer.fromColors(
                baseColor: const Color(0x1FFFFFFF),
                highlightColor: const Color(0x40FFFFFF),
                child: list,
              ),
      ),
    );
  }
}

/// Message with a "Try again" button.
class EventsErrorState extends StatelessWidget {
  /// Defaults to the standard "could not load" text in the app language.
  final String? message;
  final VoidCallback onRetry;
  const EventsErrorState({
    super.key,
    this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 8),
      child: Column(
        children: [
          const Icon(Icons.cloud_off, color: _white70, size: 48),
          const SizedBox(height: 16),
          Text(
            message ?? context.tr('events.loadError'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 18),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: Text(context.tr('common.tryAgain')),
            style: eventPrimaryButtonStyle,
          ),
        ],
      ),
    );
  }
}

final ButtonStyle eventPrimaryButtonStyle = FilledButton.styleFrom(
  backgroundColor: eventTile,
  foregroundColor: eventNavy,
  minimumSize: const Size(48, 52),
  padding: const EdgeInsets.symmetric(horizontal: 20),
  textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
);

final ButtonStyle eventSecondaryButtonStyle = OutlinedButton.styleFrom(
  foregroundColor: Colors.white,
  minimumSize: const Size(48, 52),
  padding: const EdgeInsets.symmetric(horizontal: 20),
  side: const BorderSide(color: Color(0x66FFFFFF)),
  textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
);

/// Keeps content to a readable width on tablets.
class EventsColumn extends StatelessWidget {
  final Widget child;
  const EventsColumn({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: child,
      ),
    );
  }
}
