import 'dart:convert';
import 'dart:io';

import 'package:arjun_guruji/core/links/link_resolver.dart';
import 'package:arjun_guruji/core/links/web_slugs.dart';
import 'package:arjun_guruji/features/EventManagement/domain/entity/events.dart';
import 'package:flutter_test/flutter_test.dart';

// Values made by the website's own code (see _about in the fixture), so a link
// shared from the website opens the same programme in the app.
final _vectors = jsonDecode(File('test/fixtures/web_slug_vectors.json').readAsStringSync())
    as Map<String, dynamic>;

EventEntity _event(Map<String, dynamic> v) => EventEntity(
      id: v['id'] as String,
      title: v['title'] as String,
      eventType: (v['eventType'] as String?) ?? 'Simple',
      startDate: DateTime.parse(v['start'] as String),
      endDate: DateTime.parse(v['start'] as String),
      venue: '',
      city: '',
      place: '',
      frequency: v['frequency'] as String?,
      description: '',
      interestedCount: 0,
      galleryLinks: const [],
      status: 'Upcoming',
      series: (v['series'] as String?) ?? '',
    );

void main() {
  final events = (_vectors['events'] as List).cast<Map<String, dynamic>>().map(_event).toList();
  final expected = {
    for (final v in (_vectors['events'] as List).cast<Map<String, dynamic>>()) v['id'] as String: v['slug'] as String,
  };

  test('toSlug matches the website for tricky words', () {
    for (final w in (_vectors['words'] as List).cast<Map<String, dynamic>>()) {
      expect(toSlug(w['text'] as String), w['slug'], reason: w['text'] as String);
    }
  });

  test('every live programme gets the same link name as on the website', () {
    expect(events, hasLength(greaterThan(40)));
    expect(eventSlugs(events), expected);
  });

  test('event links shared from the website or the app find the programme', () {
    for (final e in events) {
      expect(findEventByLink(events, expected[e.id]!)?.id, e.id, reason: expected[e.id]);
      expect(findEventByLink(events, Uri.encodeComponent(e.id))?.id, e.id, reason: 'by id ${e.id}');
    }
    expect(findEventByLink(events, 'no-such-programme-2020-01-01'), isNull);
    expect(findEventByLink(events, 'datta-jayanti-2026')?.title, contains('ದತ್ತನಾಥ'));
  });

  test('series links find the series', () {
    for (final s in (_vectors['series'] as List).cast<Map<String, dynamic>>()) {
      expect(findSeriesByLink(events, s['slug'] as String)?.name, s['name'], reason: s['slug'] as String);
      expect(seriesSlug(s['name'] as String), s['slug']);
    }
    expect(findSeriesByLink(events, Uri.encodeComponent('ನವರಾತ್ರಿ 2026'))?.name, 'ನವರಾತ್ರಿ 2026');
    expect(findSeriesByLink(events, 'nothing'), isNull);
  });

  test('share links use the website link name', () {
    final datta = events.firstWhere((e) => e.id == 'dB84uS23Ffk9ZW0fjPhF');
    expect(eventWebLink(datta, events), 'https://arjunguruji.vercel.app/events/${expected[datta.id]}');
    expect(seriesWebLink('ನವರಾತ್ರಿ 2026'), 'https://arjunguruji.vercel.app/events/series/navaratri-2026');
  });

  test('the app link paths resolve in the app', () {
    final link = Uri.parse('https://arjunguruji.vercel.app/events/datta-jayanti-2026');
    expect(resolveLink(link.toString()), const EventTarget('datta-jayanti-2026'));
    expect(resolveLink('https://arjunguruji.vercel.app/events/series/navaratri-2026'), const SeriesTarget('navaratri-2026'));
    expect(resolveLink('https://arjunguruji.vercel.app/events?view=calendar'), const EventsTarget());
    expect(resolveLink('https://arjunguruji.vercel.app/notices'), const NotificationsTarget());
  });

  test("a record's own slug field fixes its link, whatever the title (as on the website)", () {
    final thursday = EventEntity(
      id: 'recurringEvent1',
      title: 'ಶ್ರೀ ಗುರುನಿವಾಸದಲ್ಲಿ ಗುರುವಾರದ ಭಜನೆ',
      eventType: 'Recurring',
      startDate: DateTime.parse('2025-04-12T18:30:00Z'),
      endDate: DateTime.parse('2030-12-30T18:30:00Z'),
      venue: '', city: '', place: '', frequency: 'weekly', description: '',
      interestedCount: 0, galleryLinks: const [], status: 'Upcoming',
      linkName: ' Sai Baba Arti ',
    );
    final all = [...events.where((e) => e.id != 'recurringEvent1'), thursday];
    expect(eventSlugs(all)['recurringEvent1'], 'sai-baba-arti');
    expect(findEventByLink(all, 'sai-baba-arti')?.id, 'recurringEvent1');
    expect(eventWebLink(thursday, all), 'https://arjunguruji.vercel.app/events/sai-baba-arti');
  });
}
