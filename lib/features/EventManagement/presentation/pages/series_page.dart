import 'package:arjun_guruji/core/widgets/gradient_app_bar.dart';
import 'package:arjun_guruji/core/widgets/gradient_background.dart';
import 'package:arjun_guruji/features/EventManagement/domain/entity/events.dart';
import 'package:arjun_guruji/features/EventManagement/domain/services/event_format.dart';
import 'package:arjun_guruji/features/EventManagement/domain/services/event_schedule.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/widgets/event_widgets.dart';
import 'package:flutter/material.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

/// A festival or multi-day programme: day by day, then all its photos.
/// [events] is the one loaded list (used to open programme pages).
class SeriesPage extends StatelessWidget {
  final EventSeries series;
  final List<EventEntity> events;
  final DateTime now;

  const SeriesPage({
    super.key,
    required this.series,
    required this.events,
    required this.now,
  });

  @override
  Widget build(BuildContext context) {
    final nav = EventNav(events: events, now: now);
    // Programmes grouped by IST day.
    final days = <(int, List<EventEntity>)>[];
    for (final event in series.events) {
      final day = istDay(event.startMs);
      if (days.isEmpty || days.last.$1 != day) days.add((day, <EventEntity>[]));
      days.last.$2.add(event);
    }
    final year = yearOf(series.endMs);

    return Scaffold(
      appBar: GradientAppBar(title: context.tr('nav.events')),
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
                      if (series.imageUrl.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: ExcludeSemantics(
                              child: EventImage(
                                url: series.imageUrl,
                                height: 220,
                                width: double.infinity,
                              ),
                            ),
                          ),
                        ),
                      Semantics(
                        header: true,
                        child: Text(
                          series.name,
                          style: const TextStyle(
                            fontFamily: eventTitleFont,
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${formatRange(series.startMs, series.endMs, context.tr)} $year · '
                        '${context.tr.plural('events.programmeCount', series.events.length)}',
                        style: const TextStyle(color: eventTile, fontSize: 17),
                      ),
                      for (var i = 0; i < days.length; i++) ...[
                        EventSectionTitle(
                          '${days.length > 1 ? '${context.tr('events.dayN', {'n': i + 1})} · ' : ''}${formatDayLong(days[i].$1, context.tr)}',
                          padding: const EdgeInsets.only(top: 24, bottom: 4),
                        ),
                        EventRowList(children: [
                          for (final event in days[i].$2)
                            EventRow(
                              key: ValueKey('series-event-${event.id}'),
                              event: event,
                              nav: nav,
                              mode: EventRowMode.time,
                            ),
                        ]),
                      ],
                      if (series.photos.isNotEmpty)
                        EventSectionTitle(context.tr('common.photos'),
                            padding: const EdgeInsets.only(top: 32, bottom: 12)),
                    ],
                  ),
                ),
              ),
              if (series.photos.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                  sliver: SliverEventPhotoGrid(photos: series.photos, label: series.name),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 16)),
            ],
          ),
        ),
      ),
    );
  }
}
