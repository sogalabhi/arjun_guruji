// Ported from the website's test/eventAgenda.test.js, calendar.test.js and
// eventSchedule.test.js.
import 'package:arjun_guruji/features/EventManagement/domain/services/event_format.dart';
import 'package:arjun_guruji/features/EventManagement/domain/services/event_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

import 'event_fixtures.dart';

List<String> _ids(Iterable<AgendaItem> items) => [
      for (final item in items)
        switch (item) {
          EventItem() => item.event.id,
          SeriesItem() => 'series:${item.series.name}',
        }
    ];

void main() {
  // Thursday 17 Dec 2026, 10:00 IST.
  final now = ist('2026-12-17T10:00:00');

  group('agenda: today', () {
    test(
        'lists one-off, running multi-day and weekly programmes due today, '
        'weekly and all-day first', () {
      final evening = event('evening', '2026-12-17T18:00:00', '2026-12-17T20:00:00');
      final morning = event('morning', '2026-12-17T07:00:00', '2026-12-17T08:00:00');
      final running = event('running', '2026-12-15T09:00:00', '2026-12-18T18:00:00');
      final thursday = weekly('thursday arati', 'Thursday');
      final monday = weekly('monday arati', 'Monday');
      final today =
          agenda([evening, morning, running, thursday, monday], now).today;
      expect(today.map((e) => e.event.id),
          ['thursday arati', 'morning', 'running', 'evening']);
      bool live(String id) => today.firstWhere((e) => e.event.id == id).live;
      expect(live('running'), isTrue);
      expect(live('morning'), isFalse);
      expect(live('evening'), isFalse);
      expect(today.first.weekly, isTrue);
    });

    test('date-only events are live all day and visible through their final IST day', () {
      final allDay = event('all day', '2026-10-11T00:00:00', '2026-10-11T00:00:00');
      final at = ist('2026-10-11T23:59:00');
      final result = agenda([allDay], at).today.single;
      expect(result.live, isTrue);
      expect(allDay.isDateOnly, isTrue);
      expect(agenda([allDay], ist('2026-10-12T00:00:00')).today, isEmpty);
    });

    test('fractional-second midnight timestamps still count as date-only', () {
      final allDay = event('fraction', '2026-10-11T00:00:00.829');
      expect(allDay.isDateOnly, isTrue);
    });

    test('cancelled programmes stay listed but are never live', () {
      final cancelled = event('c', '2026-12-16T00:00:00', '2026-12-18T00:00:00',
          null, 'Simple', '', '', '', '', '', '', [], null, 'Cancelled');
      final today = agenda([cancelled], now).today.single;
      expect(today.live, isFalse);
      expect(today.event.isCancelled, isTrue);
    });
  });

  group('agenda: grouping', () {
    test('every one-off event lands in exactly one of upcoming or past unless it is today', () {
      final past = event('past', '2026-12-10T00:00:00');
      final yesterday = event('yesterday', '2026-12-16T18:00:00', '2026-12-16T20:00:00');
      final future = event('future', '2026-12-23T00:00:00');
      final result = agenda([past, yesterday, future], now);
      expect(_ids(result.upcoming), ['future']);
      expect(_ids(result.past.expand((y) => y.items)), ['yesterday', 'past']);
      expect(result.today, isEmpty);
    });

    test('a multi-day event that started yesterday is today, not lost', () {
      final running = event('running', '2026-12-16T09:00:00', '2026-12-18T18:00:00');
      final result = agenda([running], now);
      expect(result.today.single.event.id, 'running');
      expect(result.upcoming, isEmpty);
      expect(result.past, isEmpty);
    });

    test('an event that ended yesterday is past straight away (no 7-day gap)', () {
      final ended = event('ended', '2026-12-15T09:00:00', '2026-12-16T18:00:00');
      final result = agenda([ended], now);
      expect(_ids(result.past.expand((y) => y.items)), ['ended']);
    });

    test('weekly programmes are grouped by weekday, next first; ended or completed ones are dropped', () {
      final sai = weekly('sai baba arti', 'Thursday');
      final bhajan = weekly('bhajan', 'Thursday');
      final monday = weekly('monday arati', 'Monday');
      final ended = weekly('ended', 'Friday', end: '2025-12-31T00:00:00');
      final completed = weekly('completed', 'Saturday', status: 'Completed');
      final result = agenda([monday, sai, bhajan, ended, completed], now);
      expect(result.weekly.map((d) => d.day), ['thursday', 'monday']);
      expect(result.weekly[0].events.map((e) => e.id), ['sai baba arti', 'bhajan']);
      expect(result.weekly[0].next, ist('2026-12-17T00:00:00'));
      expect(result.past, isEmpty, reason: 'expired weekly programmes are not past events');
    });

    test('upcoming is soonest first', () {
      final result = agenda([
        event('later', '2026-12-30T00:00:00'),
        event('sooner', '2026-12-20T00:00:00'),
      ], now);
      expect(_ids(result.upcoming), ['sooner', 'later']);
    });

    test('past events are grouped by year, newest first', () {
      final result = agenda([
        event('2025', '2025-07-10T00:00:00'),
        event('2026a', '2026-10-20T00:00:00'),
        event('2026b', '2026-07-10T00:00:00'),
      ], now);
      expect(result.past.map((y) => '${y.year}: ${_ids(y.items).join(',')}'),
          ['2026: 2026a,2026b', '2025: 2025']);
      expect(result.pastCount, 3);
    });

    test('the year is the IST year of the end date', () {
      // 31 Dec 2025 18:45 UTC is already 1 Jan 2026 in IST.
      final e = event('ny', '2026-01-01T00:15:00');
      final result = agenda([e], now);
      expect(result.past.single.year, 2026);
    });
  });

  group('series', () {

    test('a series is one entry: upcoming while any day is ahead, past once it has ended', () {
      final running = [
        for (final (day, n) in [(16, 1), (16, 2), (17, 1), (18, 1)])
          event('nv${day}_$n', '2026-12-${day}T09:00:00', '2026-12-${day}T11:00:00',
              null, 'Simple', '', '', '', 'Navaratri 2026',
              n == 1 && day == 16 ? 'https://example.org/a.jpg' : '', '',
              ['https://example.org/b.jpg', 'https://youtu.be/x']),
      ];
      final result = agenda(running, now);
      expect(result.upcoming, hasLength(1));
      final series = (result.upcoming.single as SeriesItem).series;
      expect(series.name, 'Navaratri 2026');
      expect(series.events, hasLength(4));
      expect(series.photos, ['https://example.org/a.jpg', 'https://example.org/b.jpg']);
      expect(series.imageUrl, 'https://example.org/a.jpg');
      expect(result.today.map((e) => e.event.id), ['nv17_1'],
          reason: "today's programmes of a series are listed individually");
      expect(result.past, isEmpty);

      final ended = agenda(running, ist('2026-12-19T10:00:00'));
      expect(ended.upcoming, isEmpty);
      expect(ended.past.single.items.single, isA<SeriesItem>());
    });

    test('a series whose days are all behind today is past, not upcoming', () {
      final events = [
        event('a', '2026-10-11T09:00:00', null, null, 'Simple', '', '', '', 'Navaratri'),
        event('b', '2026-10-12T09:00:00', null, null, 'Simple', '', '', '', 'Navaratri'),
      ];
      final result = agenda(events, now);
      expect(result.upcoming, isEmpty);
      expect(_ids(result.past.single.items), ['series:Navaratri']);
    });

    test('findSeries finds a series by name, and weekly programmes never group', () {
      final events = [
        event('a', '2026-10-11T09:00:00', '2026-10-11T10:00:00', null, 'Simple', '', '', '', 'ನವರಾತ್ರಿ 2026'),
      ];
      expect(seriesList(events).single.name, 'ನವರಾತ್ರಿ 2026');
      expect(findSeries(events, 'ನವರಾತ್ರಿ 2026')!.events, hasLength(1));
      expect(findSeries(events, 'missing'), isNull);
    });

    test('members are by start; cover falls back to the first photo', () {
      final events = [
        event('late', '2026-10-12T09:00:00', null, null, 'Simple', '', '', '', 'S', '', '', ['https://x.org/2.jpg']),
        event('early', '2026-10-11T09:00:00', null, null, 'Simple', '', '', '', 'S', '', '', ['https://x.org/1.jpg']),
      ];
      final s = seriesList(events).single;
      expect(s.events.map((e) => e.id), ['early', 'late']);
      expect(s.imageUrl, 'https://x.org/1.jpg');
      expect(s.startMs, ist('2026-10-11T09:00:00').millisecondsSinceEpoch);
    });
  });

  group('venue', () {
    String named(String venue, {String city = '', String place = ''}) =>
        venueName(event('v', '2026-12-23T00:00:00', null, null, 'Simple', venue, city, place));

    test('venue names drop the postal address and links', () {
      expect(named('Sri Gurunivasa, No. 36, Geethanikethana, Sonarbeedi, Mysuru'), 'Sri Gurunivasa');
      expect(named('Santanivasa, near Ashokpuram railway station'), 'Santanivasa');
      expect(named('https://maps.app.goo.gl/x', city: 'Mysuru'), 'Mysuru');
      expect(named('', place: 'Ashrama, Harohalli'), 'Ashrama');
    });

    test('placeholder venues such as TBD are not shown', () {
      expect(named('TBD'), '');
      expect(named('TBD ', city: 'Mysuru'), 'Mysuru');
      expect(named('tba'), '');
      expect(named('-'), '');
      expect(isPlaceholder('To be announced'), isTrue);
      expect(isPlaceholder('Gurunivasa'), isFalse);
    });

    test('venueLine has no repeats or placeholders', () {
      String line(String venue, String place, String city) =>
          venueLine(event('v', '2026-12-23T00:00:00', null, null, 'Simple', venue, city, place));
      expect(line('Gurunivasa', 'Gurunivasa', 'Mysuru'), 'Gurunivasa · Mysuru');
      expect(line('gurunivasa', 'Gurunivasa', 'mysuru'), 'gurunivasa · mysuru');
      expect(line('TBD', '', 'Mysuru'), 'Mysuru');
      expect(line('https://maps.app.goo.gl/x', 'Ashrama', 'Harohalli'), 'Ashrama · Harohalli');
      expect(line('Sri Gurunivasa, No. 36', '', 'Mysuru'), 'Sri Gurunivasa, No. 36 · Mysuru');
    });
  });

  group('malformed records', () {
    test('no title, an end before the start, and a bare Firestore id title are hidden', () {
      expect(isValidEvent(event('empty', '2026-10-12T00:00:00', null, '   ')), isFalse);
      expect(isValidEvent(event('4K9TzN0hmNPOJB2WGrK4', '2026-10-12T00:00:00')), isFalse);
      expect(isValidEvent(event('backwards', '2026-10-12T00:00:00', '2026-10-11T00:00:00')), isFalse);
      expect(isValidEvent(event('ಗುರು ಪೂರ್ಣಿಮೆ', '2026-10-12T00:00:00')), isTrue);
      // A 20-character id is fine when the title is something else.
      expect(isValidEvent(event('4K9TzN0hmNPOJB2WGrK4', '2026-10-12T00:00:00', null, 'Guru Purnima')), isTrue);
    });

    test('agenda ignores malformed records', () {
      final result = agenda([
        event('4K9TzN0hmNPOJB2WGrK4', '2026-12-23T00:00:00'),
        event('x', '2026-12-23T00:00:00', null, ''),
        event('ok', '2026-12-23T00:00:00'),
      ], now);
      expect(_ids(result.upcoming), ['ok']);
    });
  });

  group('weekly occurrences', () {
    test('uses the next IST weekday, even from other time zones', () {
      final thursday = weekly('Thursday', 'Thursday');
      // 20:00 UTC on Wed 14 Oct 2026 is Thu 15 Oct 01:30 in IST.
      final next = nextWeeklyOccurrence(thursday, DateTime.parse('2026-10-14T20:00:00Z'));
      expect(next, ist('2026-10-15T00:00:00'));
      final fromWednesdayEvening = nextWeeklyOccurrence(thursday, DateTime.parse('2026-10-14T18:00:00Z'));
      expect(fromWednesdayEvening, ist('2026-10-15T00:00:00'));
      final fromWednesday = nextWeeklyOccurrence(thursday, DateTime.parse('2026-10-14T12:00:00Z'));
      expect(fromWednesday, ist('2026-10-15T00:00:00'));
    });

    test('cannot extend past the end date or precede the start date', () {
      final ended = weekly('ended', 'Thursday', start: '2025-04-12T00:00:00', end: '2026-10-12T00:00:00');
      expect(nextWeeklyOccurrence(ended, ist('2026-10-11T10:00:00')), isNull);
      final future = weekly('future', 'Thursday', start: '2026-10-20T00:00:00', end: '2030-12-31T00:00:00');
      expect(nextWeeklyOccurrence(future, ist('2026-10-11T10:00:00')), ist('2026-10-22T00:00:00'));
    });

    test('non-weekly programmes have no occurrence', () {
      expect(nextWeeklyOccurrence(event('a', '2026-10-12T00:00:00'), now), isNull);
    });
  });

  group('calendar', () {
    test('eventsOnDate shows overlapping days and bounded weekly occurrences', () {
      final multi = event('multi', '2026-10-10T00:00:00', '2026-10-12T00:00:00');
      final thursdays = weekly('weekly', 'Thursday', start: '2026-10-02T00:00:00', end: '2026-10-16T00:00:00');
      expect(eventsOnDate([multi, thursdays], '2026-10-11').map((e) => e.id), ['multi']);
      expect(eventsOnDate([multi], '2026-10-12').map((e) => e.id), ['multi']);
      expect(eventsOnDate([multi], '2026-10-13'), isEmpty);
      expect(eventsOnDate([thursdays], '2026-10-15'), hasLength(1));
      expect(eventsOnDate([thursdays], '2026-10-22'), isEmpty);
      expect(eventsOnDate([multi], 'garbage'), isEmpty);
      expect(eventsOnDate([multi], '2026-02-30'), isEmpty);
    });

    test('cancelled events remain visible on their days', () {
      final cancelled = event('cancelled', '2026-10-09T00:00:00', '2026-10-12T00:00:00',
          null, 'Simple', '', '', '', '', '', '', [], null, 'Cancelled');
      expect(eventsOnDate([cancelled], '2026-10-11'), [cancelled]);
    });

    test('IST boundaries and time labels do not depend on the phone time zone', () {
      int ms(String utc) => DateTime.parse(utc).millisecondsSinceEpoch;
      expect(dateKey(ms('2026-10-10T18:30:00Z')), '2026-10-11');
      expect(dateKey(ms('2026-10-10T18:29:59Z')), '2026-10-10');
      expect(istDay(ms('2026-10-10T18:30:00Z')) - istDay(ms('2026-10-10T18:29:59Z')), 1);
      expect(formatTime(ms('2026-03-07T18:30:00Z')), '12:00 AM');
      expect(formatTime(ms('2026-03-08T06:30:00Z')), '12:00 PM');
      expect(formatTime(ms('2026-03-08T12:30:00Z')), '6:00 PM');
      expect(formatTime(ms('2026-03-08T07:00:00Z')), '12:30 PM');
      expect(formatTime(ms('2026-03-07T20:45:00Z')), '2:15 AM');
    });

    test('month grid padding, leap days and month changes', () {
      final feb = monthCells(dayFromKey('2024-02-29')!);
      expect(feb.length % 7, 0);
      expect(feb.whereType<int>(), hasLength(29));
      expect(feb[4], dayFromKey('2024-02-01'));
      String shifted(String key, int by) => keyFromDay(shiftMonth(dayFromKey(key)!, by));
      expect(shifted('2024-01-31', 1), '2024-02-29');
      expect(shifted('2026-01-31', 1), '2026-02-28');
      expect(shifted('2026-01-31', -1), '2025-12-31');
      expect(shifted('2026-12-15', 1), '2027-01-15');
      expect(dayFromKey('2026-02-30'), isNull);
      expect(dayFromKey('2026-2-3'), isNull);
    });

    test('the month grid starts on Sunday', () {
      // 1 Oct 2026 is a Thursday: four leading blanks.
      final cells = monthCells(dayFromKey('2026-10-15')!);
      expect(cells.take(4), everyElement(isNull));
      expect(cells[4], dayFromKey('2026-10-01'));
      expect(cells.length, 35);
    });

    test('nextProgrammeDay jumps to the next day with a programme', () {
      final events = [
        event('festival', '2026-10-20T09:00:00'),
        weekly('thursdays', 'Thursday'),
      ];
      // From Sunday 11 Oct the next programme is Thursday 15 Oct.
      expect(keyFromDay(nextProgrammeDay(events, dayFromKey('2026-10-11')!)!), '2026-10-15');
      // From Friday 16 Oct the next is the festival on Tue 20 Oct.
      expect(keyFromDay(nextProgrammeDay(events, dayFromKey('2026-10-16')!)!), '2026-10-20');
      // From the festival day the next is Thursday 22 Oct.
      expect(keyFromDay(nextProgrammeDay(events, dayFromKey('2026-10-20')!)!), '2026-10-22');
      expect(nextProgrammeDay([event('past', '2026-10-01T00:00:00')], dayFromKey('2026-10-11')!), isNull);
    });
  });

  group('links and media', () {
    test('only public http(s) links are accepted', () {
      expect(publicUrl('javascript:alert(1)'), '');
      expect(publicUrl('data:text/html,hi'), '');
      expect(publicUrl('not a url'), '');
      expect(publicUrl(null), '');
      expect(publicUrl(' https://example.org/photo.jpg '), 'https://example.org/photo.jpg');
    });

    test('photos exclude videos, bad links and duplicates; videos are collected', () {
      final e = event('safe', '2026-10-11T00:00:00', null, null, 'Simple', '', '', '', '',
          'https://example.org/cover.jpg', '', [
        'javascript:alert(1)',
        'https://example.org/photo.jpg',
        'https://example.org/cover.jpg',
        'https://youtu.be/abc',
        'https://example.org/clip.mp4?x=1',
        'https://vimeo.com/123',
      ]);
      expect(e.photos, ['https://example.org/cover.jpg', 'https://example.org/photo.jpg']);
      expect(e.videos, ['https://youtu.be/abc', 'https://example.org/clip.mp4?x=1', 'https://vimeo.com/123']);
      expect(isVideoUrl('https://example.org/a.webm'), isTrue);
      expect(isVideoUrl('https://example.org/a.jpg'), isFalse);
    });
  });

  group('wording', () {
    test('dates and ranges', () {
      final start = ist('2026-10-11T09:00:00').millisecondsSinceEpoch;
      final end = ist('2026-10-20T09:00:00').millisecondsSinceEpoch;
      expect(formatRange(start, end), '11–20 Oct');
      expect(formatRange(ist('2026-09-28T00:00:00').millisecondsSinceEpoch, ist('2026-10-02T00:00:00').millisecondsSinceEpoch), '28 Sep – 2 Oct');
      expect(formatRange(start, start), '11 Oct');
      expect(shortDate(ist('2026-12-17T10:00:00').millisecondsSinceEpoch), 'Thu, 17 Dec');
      expect(formatDateLong(start), 'Sunday, 11 October 2026');
      expect(formatDateShort(start), '11 Oct 2026');
      expect(monthTitle(dayFromKey('2026-10-15')!), 'October 2026');
      expect(weekdayName('thursday'), 'Thursday');
      expect(plural(1, 'programme'), '1 programme');
      expect(plural(21, 'programme'), '21 programmes');
    });

    test('whenText', () {
      expect(whenText(event('a', '2026-12-17T18:00:00', '2026-12-17T20:30:00')), '6:00 PM – 8:30 PM');
      expect(whenText(event('a', '2026-12-17T18:00:00')), '6:00 PM');
      expect(whenText(event('a', '2026-12-17T00:00:00')), '');
      expect(whenText(event('a', '2026-10-11T00:00:00', '2026-10-20T00:00:00')), '11 Oct – 20 Oct');
    });
  });
}
