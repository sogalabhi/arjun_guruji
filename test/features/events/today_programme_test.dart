// Ports of the website's happeningNow / nextProgramme tests (eventSchedule.test.js).
import 'package:arjun_guruji/features/EventManagement/domain/services/event_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

import 'event_fixtures.dart';

void main() {
  final now = ist('2026-10-11T10:00:00');

  test('expired events marked Upcoming do not appear; active weekly programmes use their next day', () {
    final expired = event('expired', '2025-04-10T00:00:00');
    final thursday = weekly('Thursday bhajan', 'Thursday');
    final next = nextProgramme([expired, thursday], now)!;
    expect(next.event.id, thursday.id);
    expect(next.occurrence, ist('2026-10-15T00:00:00').millisecondsSinceEpoch);
    expect(next.today, false);
    expect(next.recurring, true);
  });

  test('weekly programmes appear on the current IST day, whatever the phone time zone', () {
    final next = nextProgramme([weekly('Thursday', 'Thursday')], DateTime.utc(2026, 10, 14, 20))!;
    expect(next.today, true);
    expect(next.occurrence, ist('2026-10-15T00:00:00').millisecondsSinceEpoch);
  });

  test('recurrences cannot extend past their end date or precede their start date', () {
    expect(nextProgramme([weekly('ended', 'Thursday', start: '2025-04-12T00:00:00', end: '2026-10-12T00:00:00')], now), isNull);
    final future = weekly('future', 'Thursday', start: '2026-10-20T00:00:00', end: '2030-12-31T00:00:00');
    expect(nextProgramme([future], now)!.occurrence, ist('2026-10-22T00:00:00').millisecondsSinceEpoch);
  });

  test('ongoing multi-day programmes take precedence over future events', () {
    final ongoing = event('ongoing', '2026-10-09T09:00:00', '2026-10-13T18:00:00');
    final future = event('future', '2026-10-12T09:00:00', '2026-10-12T11:00:00');
    expect(nextProgramme([future, ongoing], now)!.event.id, 'ongoing');
  });

  test('cancelled and completed programmes, and earlier timed events today, are excluded', () {
    final pastToday = event('finished', '2026-10-11T07:00:00', '2026-10-11T09:00:00');
    expect(
      nextProgramme([
        event('cancelled', '2026-10-12T09:00:00', '2026-10-12T11:00:00', null, 'Simple', '', '', '', '', '', '', [], null, 'Cancelled'),
        event('completed', '2026-10-12T09:00:00', '2026-10-12T11:00:00', null, 'Simple', '', '', '', '', '', '', [], null, 'Completed'),
        pastToday,
      ], now),
      isNull,
    );
  });

  test('date-only events remain visible throughout their final IST day', () {
    final allDay = event('all day', '2026-10-11T00:00:00');
    final p = nextProgramme([allDay], now)!;
    expect(p.today, true);
    expect(p.dateOnly, true);
    expect(nextProgramme([allDay], ist('2026-10-12T00:00:00')), isNull);
  });

  test('happening now lists running one-off programmes, not later, ended, weekly or cancelled ones', () {
    final running = event('running', '2026-10-11T09:00:00', '2026-10-11T13:00:00');
    final later = event('later', '2026-10-11T18:00:00', '2026-10-11T20:30:00');
    final ended = event('ended', '2026-10-11T06:00:00', '2026-10-11T08:00:00');
    final allDay = event('allDay', '2026-10-11T00:00:00');
    final multiDay = event('multiDay', '2026-10-09T09:00:00', '2026-10-13T20:00:00');
    final sunday = weekly('weekly', 'Sunday');
    final cancelled = event('cancelled', '2026-10-11T09:00:00', '2026-10-11T13:00:00', null, 'Simple', '', '', '', '', '', '', [], null, 'Cancelled');
    final live = happeningNow([later, ended, running, allDay, multiDay, sunday, cancelled], now);
    expect(live.map((p) => p.event.id), ['multiDay', 'allDay', 'running']);
    expect(live.every((p) => p.live), isTrue);
    expect(live[1].dateOnly, true);
    expect(happeningNow([running], ist('2026-10-11T13:00:00')), isEmpty);
  });

  test("today's programme comes before an earlier-dated upcoming one only when it is today", () {
    final tomorrow = event('tomorrow', '2026-10-12T09:00:00', '2026-10-12T10:00:00');
    final tonight = event('tonight', '2026-10-11T18:00:00', '2026-10-11T19:00:00');
    expect(nextProgramme([tomorrow, tonight], now)!.event.id, 'tonight');
    expect(nextProgramme([tomorrow], now)!.today, false);
  });
}
