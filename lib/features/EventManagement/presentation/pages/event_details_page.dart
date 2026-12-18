import 'package:arjun_guruji/core/widgets/gradient_app_bar.dart';
import 'package:arjun_guruji/core/widgets/gradient_background.dart';
import 'package:arjun_guruji/features/Contact/presentation/pages/contact_page.dart';
import 'package:arjun_guruji/core/links/web_slugs.dart';
import 'package:arjun_guruji/features/EventManagement/domain/entity/events.dart';
import 'package:arjun_guruji/features/EventManagement/domain/services/event_format.dart';
import 'package:arjun_guruji/features/EventManagement/domain/services/event_schedule.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/widgets/event_widgets.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

/// The page on the website for a programme. The site redirects Firestore ids
/// to its readable address.

/// Directions for a programme: its map link, a link in the venue field, or a
/// Google Maps search for the venue line. Empty if there is nothing to search.
String eventDirectionsUrl(EventEntity event) {
  final link = publicUrl(event.mapUrl);
  if (link.isNotEmpty) return link;
  final venueLink = publicUrl(event.venue);
  if (venueLink.isNotEmpty) return venueLink;
  final line = venueLine(event);
  return line.isEmpty
      ? ''
      : 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeQueryComponent(line)}';
}

/// One programme: photo, date and time, venue, Directions and Share, then
/// About, Schedule, Photos and Videos. [events] is the one loaded list (for
/// the series link); [now] decides "Today" and "has ended".
class EventDetailsPage extends StatelessWidget {
  final EventEntity event;
  final List<EventEntity> events;
  final DateTime now;

  const EventDetailsPage({
    super.key,
    required this.event,
    required this.now,
    this.events = const [],
  });

  Future<void> _open(BuildContext context, String url) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.tr('events.openLinkError');
    var ok = false;
    try {
      ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok) {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final nowMs = now.millisecondsSinceEpoch;
    final photos = event.photos;
    final videos = event.videos;
    final weekly = event.type == 'recurring';
    final next = weekly ? nextWeeklyOccurrence(event, now) : null;
    final venue = venueLine(event);
    final directions = eventDirectionsUrl(event);
    final multiDay = istDay(event.startMs) != istDay(event.endMs);
    final when = weekly
        ? tr('events.every', {'day': weekdayName(event.day, tr)})
        : multiDay
            ? '${formatDateLong(event.startMs, tr)} – ${formatDateLong(event.endMs, tr)}'
            : formatDateLong(event.startMs, tr);
    final time = !weekly && !event.isDateOnly
        ? '${formatTime(event.startMs, tr)}'
            '${event.endMs > event.startMs && !multiDay ? ' – ${formatTime(event.endMs, tr)}' : ''} IST'
        : '';
    final ended = !weekly && istDay(event.endMs) < istDay(nowMs);
    final series = event.seriesName.isEmpty ? null : findSeries(events, event.seriesName);
    final description = plainDescription(event.description);
    final activities = (event.activities ?? []).where((a) => a.activity.trim().isNotEmpty).toList();
    final nav = EventNav(events: events, now: now);

    const white85 = Color(0xD9FFFFFF);
    const sectionGap = SizedBox(height: 24);

    return Scaffold(
      appBar: GradientAppBar(title: tr('nav.event')),
      body: GradientBackground(
        child: EventsColumn(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (photos.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Semantics(
                            button: true,
                            label: tr('events.openPhotoFull'),
                            onTap: () => openEventPhotos(context, photos, 0),
                            excludeSemantics: true,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: InkWell(
                                onTap: () => openEventPhotos(context, photos, 0),
                                child: Stack(
                                  children: [
                                    EventImage(
                                      url: photos.first,
                                      width: double.infinity,
                                      fit: BoxFit.fitWidth,
                                    ),
                                    Positioned(
                                      right: 10,
                                      bottom: 10,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(alpha: 0.6),
                                          borderRadius: BorderRadius.circular(16),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.zoom_out_map,
                                                color: Colors.white, size: 18),
                                            const SizedBox(width: 6),
                                            Text(tr('events.openPhoto'),
                                                style: const TextStyle(
                                                    color: Colors.white, fontSize: 14)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (event.isCancelled)
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            border: Border.all(color: eventTile),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            tr('events.cancelledNote'),
                            style: const TextStyle(
                              color: eventTile,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      if (series != null)
                        InkWell(
                          onTap: () => nav.openSeries(context, series),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    series.name,
                                    style: const TextStyle(
                                      fontFamily: eventTitleFont,
                                      color: eventTile,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const Icon(Icons.chevron_right, color: eventTile),
                              ],
                            ),
                          ),
                        ),
                      Semantics(
                        header: true,
                        child: Text(
                          event.name,
                          style: const TextStyle(
                            fontFamily: eventTitleFont,
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(when,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w600)),
                      if (weekly && next != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          istDay(next.millisecondsSinceEpoch) == istDay(nowMs)
                              ? tr('common.today')
                              : tr('events.next', {'date': formatDateLong(next.millisecondsSinceEpoch, tr)}),
                          style: const TextStyle(color: white85, fontSize: 19),
                        ),
                      ],
                      if (weekly && next == null) ...[
                        const SizedBox(height: 4),
                        Text(tr('events.noLongerWeekly'),
                            style: const TextStyle(color: white85, fontSize: 19)),
                      ],
                      if (time.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(time, style: const TextStyle(color: white85, fontSize: 19)),
                      ],
                      if (ended) ...[
                        const SizedBox(height: 4),
                        Text(tr('events.ended'),
                            style: const TextStyle(color: Color(0xB3FFFFFF), fontSize: 16)),
                      ],
                      if (venue.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(venue,
                            style: const TextStyle(color: white85, fontSize: 17, height: 1.4)),
                      ],
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          if (directions.isNotEmpty) ...[
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: () => _open(context, directions),
                                style: eventPrimaryButtonStyle,
                                icon: const Icon(Icons.place_outlined),
                                label: Text(tr('events.directions')),
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => Share.share('${event.name}\n${eventWebLink(event, events)}'),
                              style: eventSecondaryButtonStyle,
                              icon: const Icon(Icons.share_outlined),
                              label: Text(tr('events.share')),
                            ),
                          ),
                        ],
                      ),
                      if ((event.guest ?? '').trim().isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Text(tr('events.guest', {'name': event.guest!.trim()}),
                            style: const TextStyle(color: Colors.white, fontSize: 17)),
                      ],
                      if (description.isNotEmpty) ...[
                        sectionGap,
                        EventSectionTitle(tr('events.about'),
                            padding: const EdgeInsets.only(bottom: 8)),
                        Text(
                          description,
                          style: const TextStyle(
                            fontFamily: eventTitleFont,
                            color: Colors.white,
                            fontSize: 18,
                            height: 1.6,
                          ),
                        ),
                      ],
                      if (activities.isNotEmpty) ...[
                        sectionGap,
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            EventSectionTitle(tr('events.schedule'),
                                padding: EdgeInsets.zero),
                            const SizedBox(width: 8),
                            Text('· ${tr('events.timesIst')}',
                                style: const TextStyle(color: Color(0xB3FFFFFF), fontSize: 15)),
                          ],
                        ),
                        EventRowList(children: [
                          for (final a in activities)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: 84,
                                    child: Text(
                                      a.time.trim().isEmpty ? '—' : a.time.trim(),
                                      style: const TextStyle(
                                        color: eventTile,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(a.activity.trim(),
                                            style: const TextStyle(
                                              fontFamily: eventTitleFont,
                                              color: Colors.white,
                                              fontSize: 18,
                                            )),
                                        if (a.venue.trim().isNotEmpty)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 2),
                                            child: Text(a.venue.trim(),
                                                style: const TextStyle(
                                                    color: Color(0xCCFFFFFF), fontSize: 16)),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ]),
                      ],
                      if (weekly && activities.isEmpty) ...[
                        const SizedBox(height: 12),
                        InkWell(
                          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => const ContactPage(),
                          )),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text.rich(
                                TextSpan(
                                  text: '${tr('events.timeContactPre')} ',
                                  children: [
                                    TextSpan(
                                      text: tr('events.timeContactLink'),
                                      style: const TextStyle(
                                        decoration: TextDecoration.underline,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const TextSpan(text: '.'),
                                  ],
                                ),
                                style: const TextStyle(color: Colors.white, fontSize: 17),
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (photos.length > 1)
                        EventSectionTitle(tr('common.photos'),
                            padding: const EdgeInsets.only(top: 28, bottom: 12)),
                    ],
                  ),
                ),
              ),
              if (photos.length > 1)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverEventPhotoGrid(photos: photos, label: event.name),
                ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
                sliver: SliverToBoxAdapter(
                  child: videos.isEmpty
                      ? null
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            EventSectionTitle(tr('events.videos'),
                                padding: const EdgeInsets.only(top: 28, bottom: 8)),
                            for (var i = 0; i < videos.length; i++)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: OutlinedButton.icon(
                                  onPressed: () => _open(context, videos[i]),
                                  style: eventSecondaryButtonStyle,
                                  icon: const Icon(Icons.play_circle_outline),
                                  label: Text(videos.length > 1
                                      ? tr('events.watchVideoN', {'n': i + 1})
                                      : tr('events.watchVideo')),
                                ),
                              ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
