import 'package:arjun_guruji/features/EventManagement/domain/entity/activity.dart';
import 'package:arjun_guruji/features/EventManagement/domain/entity/events.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/pages/event_details_page.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/pages/series_page.dart';
import 'package:arjun_guruji/features/EventManagement/domain/services/event_schedule.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/widgets/event_widgets.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/widgets/events_view.dart';
import 'package:arjun_guruji/features/Panchang/data/panchang_loader.dart';
import 'package:arjun_guruji/features/Panchang/presentation/pages/panchang_page.dart';
import 'package:arjun_guruji/features/Panchang/presentation/widgets/panchang_sections.dart';
import 'package:arjun_guruji/features/Settings/domain/usecases/get_settings_usecase.dart';
import 'package:arjun_guruji/features/Settings/domain/usecases/save_settings_usecase.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:arjun_guruji/core/links/web_slugs.dart';
import 'package:flutter_test/flutter_test.dart';

import 'event_fixtures.dart';

// Thursday 17 Dec 2026, 10:00 IST.
final now = ist('2026-12-17T10:00:00');

const gurunivasa = 'Sri Gurunivasa, No. 36, Geethanikethana, Sonarbeedi, Mysuru';

Future<void> pumpScreen(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(390, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(body: child),
  ));
  await tester.pump();
}

Future<void> pumpView(WidgetTester tester, List<EventEntity> events,
        {DateTime? at}) =>
    pumpScreen(tester, EventsView(events: events, now: at ?? now));

List<EventEntity> sampleEvents() => [
      weekly('Sai Baba Arti', 'Thursday', venue: gurunivasa, city: 'Mysuru'),
      weekly('Monday Bhajan', 'Monday', venue: 'Arjun Aashraya, Mysuru'),
      event('Running Homa', '2026-12-16T09:00:00', '2026-12-18T18:00:00', null,
          'Simple', gurunivasa),
      event('Datta Jayanti', '2026-12-24T18:00:00', '2026-12-24T20:30:00', null,
          'Simple', gurunivasa),
      event('Navaratri Day 1', '2026-10-11T00:00:00', null, 'Sri Mahaganapati Homa',
          'Simple', gurunivasa, '', '', 'Navaratri 2026', '', '',
          ['https://example.org/a.jpg']),
      event('Navaratri Day 2', '2026-10-12T00:00:00', null, 'Navagraha Homa',
          'Simple', gurunivasa, '', '', 'Navaratri 2026'),
      event('Navaratri Day 10', '2026-10-20T00:00:00', null, 'Vijayadashami',
          'Simple', gurunivasa, '', '', 'Navaratri 2026'),
      for (var i = 0; i < 6; i++)
        event('Old $i', '2025-0${i + 1}-10T00:00:00', null, 'Old programme $i',
            'Simple', gurunivasa),
    ];

void main() {
  panchangTests();
  group('List', () {
    testWidgets('shows Today, Coming up, Every week and Past programmes', (tester) async {
      await pumpView(tester, sampleEvents());

      expect(find.text('TODAY · THU, 17 DEC'), findsOneWidget);
      // Today: the weekly programme (Weekly block) and the running one.
      expect(find.text('Sai Baba Arti'), findsNWidgets(2)); // today + every week
      expect(find.text('WEEKLY'), findsOneWidget);
      expect(find.text('Happening now'), findsOneWidget);
      expect(find.text('Running Homa'), findsOneWidget);

      expect(find.text('COMING UP'), findsOneWidget);
      expect(find.text('Datta Jayanti'), findsOneWidget);
      expect(find.text('6:00 PM – 8:30 PM · Sri Gurunivasa'), findsOneWidget);

      expect(find.text('EVERY WEEK'), findsOneWidget);
      expect(find.text('Today · Sri Gurunivasa'), findsOneWidget);
      expect(find.text('Monday Bhajan'), findsOneWidget);
      expect(find.text('Next: 21 Dec · Arjun Aashraya'), findsOneWidget);

      expect(find.text('PAST PROGRAMMES'), findsOneWidget);
      // The series is one row, not three.
      expect(find.text('Navaratri 2026'), findsOneWidget);
      expect(find.text('11–20 Oct · 3 programmes · 1 photo'), findsOneWidget);
      expect(find.text('Sri Mahaganapati Homa'), findsNothing);
      expect(find.text('2026'), findsOneWidget);
      expect(find.text('2025'), findsOneWidget);
    });

    testWidgets('upcoming series show "Under way" once started', (tester) async {
      final events = [
        for (var d = 16; d <= 19; d++)
          event('n$d', '2026-12-${d}T09:00:00', '2026-12-${d}T11:00:00', 'Homa $d',
              'Simple', 'Gurunivasa', '', '', 'Navaratri'),
      ];
      await pumpView(tester, events);
      expect(find.text('Under way'), findsOneWidget);
      expect(find.text('16–19 Dec · 4 programmes'), findsOneWidget);
      // Today's programme from the series is also listed under Today.
      expect(find.text('Homa 17'), findsOneWidget);
    });

    testWidgets('shows 5 past programmes, then "Show older programmes (N)"', (tester) async {
      await pumpView(tester, sampleEvents());
      // 6 old ones + the series = 7 past items; 5 shown, 2 older.
      expect(find.text('Show older programmes (2)'), findsOneWidget);
      expect(find.text('Old programme 0'), findsNothing);
      expect(find.text('Old programme 5'), findsOneWidget);

      await tester.tap(find.text('Show older programmes (2)'));
      await tester.pump();
      expect(find.text('Old programme 0'), findsOneWidget);
      expect(find.text('Show fewer'), findsOneWidget);
      expect(find.textContaining('Show older'), findsNothing);
    });

    testWidgets('past rows show photo counts', (tester) async {
      final events = [
        event('p', '2026-10-01T00:00:00', null, 'Guru Pooja', 'Simple', gurunivasa, '',
            '', '', '', '', ['https://example.org/1.jpg', 'https://example.org/2.jpg']),
      ];
      await pumpView(tester, events);
      expect(find.text('Sri Gurunivasa · 2 photos'), findsOneWidget);
    });

    testWidgets('empty Coming up says weekly programmes continue; no Today section', (tester) async {
      await pumpView(tester, [weekly('Monday Bhajan', 'Monday')]);
      expect(find.textContaining('TODAY ·'), findsNothing);
      expect(find.text('No special programmes announced yet. Weekly programmes continue as usual.'),
          findsOneWidget);
      expect(find.text('EVERY WEEK'), findsOneWidget);
      expect(find.text('Next: 21 Dec'), findsOneWidget);
      expect(find.text('PAST PROGRAMMES'), findsNothing);
    });

    testWidgets('with no weekly programmes the empty text does not promise any', (tester) async {
      await pumpView(tester, []);
      expect(find.text('No special programmes announced yet.'), findsOneWidget);
      expect(find.text('EVERY WEEK'), findsNothing);
      expect(find.textContaining('Will be updated'), findsNothing);
    });

    testWidgets('weekly programme due tomorrow says Tomorrow', (tester) async {
      await pumpView(tester, [weekly('Friday Puja', 'Friday', city: 'Mysuru')]);
      expect(find.text('Tomorrow · Mysuru'), findsOneWidget);
    });

    testWidgets('malformed records are hidden', (tester) async {
      await pumpView(tester, [
        event('4K9TzN0hmNPOJB2WGrK4', '2026-12-24T00:00:00'),
        event('blank', '2026-12-24T00:00:00', null, ' '),
        event('Good one', '2026-12-24T00:00:00'),
      ]);
      expect(find.text('Good one'), findsOneWidget);
      expect(find.text('4K9TzN0hmNPOJB2WGrK4'), findsNothing);
    });

    testWidgets('IST decides today, not the phone time zone', (tester) async {
      // 18:40 UTC on Wed 16 Dec is already Thu 17 Dec 00:10 in IST.
      final almostMidnightUtc = DateTime.parse('2026-12-16T18:40:00Z');
      await pumpView(tester, [weekly('Sai Baba Arti', 'Thursday')], at: almostMidnightUtc);
      expect(find.text('TODAY · THU, 17 DEC'), findsOneWidget);
    });

    testWidgets('rows are at least 48 dp tall', (tester) async {
      await pumpView(tester, sampleEvents());
      final rows = tester.widgetList<EventRowTile>(find.byType(EventRowTile));
      expect(rows, isNotEmpty);
      for (final element in find.byType(EventRowTile).evaluate()) {
        expect(element.size!.height, greaterThanOrEqualTo(48));
      }
    });
  });

  group('List | Calendar switch', () {
    testWidgets('switches between the two views without refetching', (tester) async {
      await pumpView(tester, sampleEvents());
      expect(find.text('COMING UP'), findsOneWidget);
      expect(find.text('December 2026'), findsNothing);

      await tester.tap(find.text('Calendar'));
      await tester.pump();
      expect(find.text('December 2026'), findsOneWidget);
      expect(find.text('COMING UP'), findsNothing);

      await tester.tap(find.text('List'));
      await tester.pump();
      expect(find.text('COMING UP'), findsOneWidget);
    });

    testWidgets('both segments say what they are in words and are selected for assistive tech', (tester) async {
      await pumpView(tester, []);
      final handle = tester.ensureSemantics();
      final list = tester.getSemantics(find.text('List'));
      final calendar = tester.getSemantics(find.text('Calendar'));
      expect(list, matchesSemantics(label: 'List', isSelected: true, hasSelectedState: true, isButton: true, hasTapAction: true));
      expect(calendar, matchesSemantics(label: 'Calendar', hasSelectedState: true, isButton: true, hasTapAction: true));
      handle.dispose();
    });
  });

  group('Calendar', () {
    Future<void> openCalendar(WidgetTester tester, List<EventEntity> events) async {
      await pumpView(tester, events);
      await tester.tap(find.text('Calendar'));
      await tester.pump();
    }

    testWidgets("shows the month, today's programmes underneath, and dots on days with programmes", (tester) async {
      await openCalendar(tester, sampleEvents());
      expect(find.text('December 2026'), findsOneWidget);
      expect(find.text('THURSDAY, 17 DECEMBER 2026'), findsOneWidget);
      expect(find.text('WEEKLY'), findsOneWidget);
      expect(find.text('ALL'), findsOneWidget);
      // Running Homa spans 16-18 Dec: shown as an all-day span on this day.
      expect(find.text('Running Homa'), findsOneWidget);
      expect(find.text('16 Dec – 18 Dec · Sri Gurunivasa'), findsOneWidget);
      // Dots: weekly Thursdays, the running homa and Datta Jayanti on the 24th.
      expect(find.byKey(ValueKey('dot-${dayFromYmd(2026, 12, 17)}')), findsOneWidget);
      expect(find.byKey(ValueKey('dot-${dayFromYmd(2026, 12, 24)}')), findsOneWidget);
      expect(find.byKey(ValueKey('dot-${dayFromYmd(2026, 12, 19)}')), findsNothing);
      expect(find.text('Back to today'), findsNothing);
      expect(find.text('Panchang for this day'), findsOneWidget);
    });

    testWidgets('a timed programme leads with its time', (tester) async {
      await openCalendar(tester, sampleEvents());
      await tester.tap(find.bySemanticsLabel(RegExp('Thursday, 24 December 2026')));
      await tester.pump();
      expect(find.text('THURSDAY, 24 DECEMBER 2026'), findsOneWidget);
      expect(find.text('6:00'), findsOneWidget);
      expect(find.text('PM'), findsOneWidget);
      expect(find.text('Datta Jayanti'), findsOneWidget);
    });

    testWidgets('an empty day says so and offers the next programme', (tester) async {
      await openCalendar(tester, sampleEvents());
      await tester.tap(find.bySemanticsLabel(RegExp('Friday, 18 December 2026')));
      await tester.pump();
      // Running Homa covers the 18th.
      expect(find.text('No programmes on this day.'), findsNothing);
      expect(find.text('Running Homa'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel(RegExp('Saturday, 19 December 2026')));
      await tester.pump();
      expect(find.text('No programmes on this day.'), findsOneWidget);
      expect(find.text('Next programme: 21 Dec 2026'), findsOneWidget);

      await tester.tap(find.text('Next programme: 21 Dec 2026'));
      await tester.pump();
      expect(find.text('MONDAY, 21 DECEMBER 2026'), findsOneWidget);
      expect(find.text('Monday Bhajan'), findsOneWidget);
    });

    testWidgets('month arrows move the month; Back to today returns', (tester) async {
      await openCalendar(tester, sampleEvents());
      await tester.tap(find.byTooltip('Next month'));
      await tester.pump();
      expect(find.text('January 2027'), findsOneWidget);
      expect(find.text('Back to today'), findsOneWidget);

      await tester.tap(find.byTooltip('Previous month'));
      await tester.pump();
      await tester.tap(find.byTooltip('Previous month'));
      await tester.pump();
      expect(find.text('November 2026'), findsOneWidget);

      await tester.tap(find.text('Back to today'));
      await tester.pump();
      expect(find.text('December 2026'), findsOneWidget);
      expect(find.text('THURSDAY, 17 DECEMBER 2026'), findsOneWidget);
      expect(find.text('Back to today'), findsNothing);
    });

    testWidgets('a day with nothing ahead has no Next programme link', (tester) async {
      await openCalendar(tester, [event('past', '2026-10-01T00:00:00')]);
      expect(find.text('No programmes on this day.'), findsOneWidget);
      expect(find.textContaining('Next programme'), findsNothing);
    });

    testWidgets('day cells and arrows are at least 48 dp', (tester) async {
      await openCalendar(tester, sampleEvents());
      for (final label in ['Previous month', 'Next month']) {
        final size = tester.getSize(find.byTooltip(label));
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
      final cell = tester.getSize(find.bySemanticsLabel(RegExp('Friday, 4 December 2026')));
      expect(cell.height, greaterThanOrEqualTo(48));
      expect(cell.width, greaterThanOrEqualTo(48));
    });
  });

  group('Large text', () {
    // Older users often set the phone's text size to the maximum.
    Future<void> pumpLarge(WidgetTester tester, Widget child) async {
      tester.view.physicalSize = const Size(360, 6000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.6)),
          child: child!,
        ),
        home: Scaffold(body: child),
      ));
      await tester.pump();
    }

    testWidgets('list, calendar, details and series lay out without overflow', (tester) async {
      await pumpLarge(tester, EventsView(events: sampleEvents(), now: now));
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Calendar'));
      await tester.pump();
      expect(tester.takeException(), isNull);

      final events = sampleEvents();
      await pumpLarge(tester, EventDetailsPage(event: events.first, events: events, now: now));
      expect(tester.takeException(), isNull);
      final series = findSeries(events, 'Navaratri 2026')!;
      await pumpLarge(tester, SeriesPage(series: series, events: events, now: now));
      expect(tester.takeException(), isNull);
    });
  });

  group('States', () {
    testWidgets('error state offers Try again', (tester) async {
      var retried = 0;
      await pumpScreen(tester, EventsErrorState(onRetry: () => retried++));
      expect(find.text('Try again'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      expect(retried, 1);
    });

    testWidgets('loading skeleton builds, with and without reduce-motion', (tester) async {
      await pumpScreen(tester, const EventsSkeleton());
      expect(find.bySemanticsLabel('Loading programmes'), findsOneWidget);
      await tester.pumpWidget(const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(body: EventsSkeleton()),
        ),
      ));
      expect(find.byType(EventsSkeleton), findsOneWidget);
    });
  });

  group('Event details', () {
    Future<void> pumpDetails(WidgetTester tester, EventEntity e, {List<EventEntity>? all}) =>
        pumpScreen(tester, EventDetailsPage(event: e, events: all ?? [e], now: now));

    testWidgets('weekly programme: Every Thursday, Today, contact link, no activities', (tester) async {
      await pumpDetails(
          tester, weekly('Sai Baba Arti', 'Thursday', venue: gurunivasa, city: 'Mysuru',
              description: 'Weekly arti'));
      expect(find.text('Every Thursday'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.textContaining('For the time, please contact the trust.', findRichText: true), findsOneWidget);
      expect(find.text('Directions'), findsOneWidget);
      expect(find.text('Share'), findsOneWidget);
      expect(find.text('Weekly arti'), findsOneWidget);
      expect(find.textContaining('Schedule:'), findsNothing);
      expect(find.textContaining('Interested'), findsNothing);
    });

    testWidgets('weekly programme on another day says Next: with the full date', (tester) async {
      await pumpDetails(tester, weekly('Monday Bhajan', 'Monday'));
      expect(find.text('Every Monday'), findsOneWidget);
      expect(find.text('Next: Monday, 21 December 2026'), findsOneWidget);
    });

    testWidgets('upcoming timed programme shows its time in IST and venue line without repeats', (tester) async {
      await pumpDetails(
          tester,
          event('d', '2026-12-24T18:00:00', '2026-12-24T20:30:00', 'Datta Jayanti', 'Simple',
              'Gurunivasa', 'mysuru', 'Gurunivasa'));
      expect(find.text('Thursday, 24 December 2026'), findsOneWidget);
      expect(find.text('6:00 PM – 8:30 PM IST'), findsOneWidget);
      expect(find.text('Gurunivasa · mysuru'), findsOneWidget);
      expect(find.text('This programme has ended.'), findsNothing);
    });

    testWidgets('past programme says it has ended; TBD venue is not shown', (tester) async {
      await pumpDetails(tester, event('p', '2026-10-11T00:00:00', null, 'Homa', 'Simple', 'TBD', 'Mysuru'));
      expect(find.text('Sunday, 11 October 2026'), findsOneWidget);
      expect(find.text('This programme has ended.'), findsOneWidget);
      expect(find.text('Mysuru'), findsOneWidget);
      expect(find.text('TBD'), findsNothing);
      expect(find.textContaining(' IST'), findsNothing, reason: 'date-only: no time');
    });

    testWidgets('schedule has a time column and says times are in IST', (tester) async {
      await pumpDetails(
          tester,
          weekly('Sai Baba Arti', 'Thursday', activities: [
            ActivityEntity(time: '6:00 PM', activity: 'Bhajans', venue: 'Hall'),
            ActivityEntity(time: '7:00 PM', activity: 'Arti', venue: ''),
            ActivityEntity(time: '', activity: '  ', venue: 'dropped'),
          ]));
      expect(find.text('SCHEDULE'), findsOneWidget);
      expect(find.text('· times in IST'), findsOneWidget);
      expect(find.text('6:00 PM'), findsOneWidget);
      expect(find.text('Bhajans'), findsOneWidget);
      expect(find.text('Hall'), findsOneWidget);
      expect(find.text('dropped'), findsNothing);
      expect(find.textContaining('contact the trust', findRichText: true), findsNothing);
    });

    testWidgets('a series link is shown when the programme belongs to a series', (tester) async {
      final a = event('a', '2026-10-11T00:00:00', null, 'Day one', 'Simple', '', '', '', 'Navaratri 2026');
      final b = event('b', '2026-10-12T00:00:00', null, 'Day two', 'Simple', '', '', '', 'Navaratri 2026');
      await pumpDetails(tester, a, all: [a, b]);
      expect(find.text('Navaratri 2026'), findsOneWidget);
    });

    testWidgets('no Directions button without anywhere to search; Share stays', (tester) async {
      await pumpDetails(tester, event('x', '2026-12-24T00:00:00', null, 'Somewhere'));
      expect(find.text('Directions'), findsNothing);
      expect(find.text('Share'), findsOneWidget);
    });

    testWidgets('cancelled programmes say so', (tester) async {
      await pumpDetails(
          tester,
          event('x', '2026-12-24T00:00:00', null, 'Somewhere', 'Simple', '', '', '', '', '', '',
              [], null, 'Cancelled'));
      expect(find.text('This programme has been cancelled.'), findsOneWidget);
    });

    testWidgets('videos open from links; photos are not listed as videos', (tester) async {
      await pumpDetails(
          tester,
          event('x', '2026-12-24T00:00:00', null, 'Somewhere', 'Simple', '', '', '', '', '', '',
              ['https://youtu.be/abc', 'https://vimeo.com/1']));
      expect(find.text('VIDEOS'), findsOneWidget);
      expect(find.text('Watch video 1'), findsOneWidget);
      expect(find.text('Watch video 2'), findsOneWidget);
      expect(find.text('PHOTOS'), findsNothing);
    });

    test('share link and directions', () {
      final e = event('ಗುರು ಪೂರ್ಣಿಮೆ', '2026-12-24T00:00:00', null, 'Guru Purnima', 'Simple',
          'Gurunivasa', 'Mysuru');
      // The website's link name: English letters, the title plus the date in India.
      expect(eventWebLink(e, [e]), matches(RegExp(r'^https://arjunguruji\.vercel\.app/events/guru-purnima-2026-12-2[34]$')));
      expect(eventDirectionsUrl(e),
          'https://www.google.com/maps/search/?api=1&query=Gurunivasa+%C2%B7+Mysuru');
      final withMap = event('m', '2026-12-24T00:00:00', null, 'M', 'Simple', '', '', '', '', '',
          'https://maps.app.goo.gl/abc');
      expect(eventDirectionsUrl(withMap), 'https://maps.app.goo.gl/abc');
      final venueLink = event('v', '2026-12-24T00:00:00', null, 'V', 'Simple', 'https://maps.app.goo.gl/venue');
      expect(eventDirectionsUrl(venueLink), 'https://maps.app.goo.gl/venue');
      expect(eventDirectionsUrl(event('n', '2026-12-24T00:00:00')), '');
    });
  });

  group('Series page', () {
    testWidgets('shows the range, then each day with its programmes', (tester) async {
      final events = [
        event('a1', '2026-10-11T00:00:00', null, 'Lalitha Sahasranama', 'Simple', gurunivasa, '', '', 'Navaratri 2026'),
        event('a2', '2026-10-11T18:00:00', '2026-10-11T19:00:00', 'Music', 'Simple', 'Hall', '', '', 'Navaratri 2026'),
        event('b1', '2026-10-12T00:00:00', null, 'Navagraha Homa', 'Simple', gurunivasa, '', '', 'Navaratri 2026'),
      ];
      final series = findSeries(events, 'Navaratri 2026')!;
      await pumpScreen(tester, SeriesPage(series: series, events: events, now: now));
      expect(find.text('Navaratri 2026'), findsOneWidget);
      expect(find.text('11–12 Oct 2026 · 3 programmes'), findsOneWidget);
      expect(find.text('DAY 1 · SUNDAY, 11 OCTOBER 2026'), findsOneWidget);
      expect(find.text('DAY 2 · MONDAY, 12 OCTOBER 2026'), findsOneWidget);
      expect(find.text('ALL'), findsNWidgets(2));
      expect(find.text('6:00'), findsOneWidget);
      expect(find.text('PHOTOS'), findsNothing);
    });
  });
}

class _FakeGetSettings implements GetSettingsUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeSaveSettings implements SaveSettingsUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void panchangTests() {
  group('Panchang', () {
    Future<void> pumpWithSettings(WidgetTester tester, Widget child) async {
      tester.view.physicalSize = const Size(390, 3200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(BlocProvider<SettingsBloc>(
        create: (_) => SettingsBloc(
          getSettingsUseCase: _FakeGetSettings(),
          saveSettingsUseCase: _FakeSaveSettings(),
        ),
        child: MaterialApp(home: Scaffold(body: child)),
      ));
      await tester.pump();
    }

    testWidgets('the calendar links to the Panchang page for the selected day', (tester) async {
      panchangInlineForTests = true;
      addTearDown(() => panchangInlineForTests = false);
      await pumpWithSettings(tester, EventsView(events: sampleEvents(), now: now));
      await tester.tap(find.text('Calendar'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel(RegExp('Thursday, 24 December 2026')));
      await tester.pump();
      await tester.tap(find.text('Panchang for this day'));
      await tester.pumpAndSettle();
      expect(find.byType(PanchangPage), findsOneWidget);
      expect(find.text('Thursday, 24 December 2026'), findsOneWidget);
      expect(find.byType(PanchangDetailsView), findsOneWidget);
      expect(find.textContaining('Panchang'), findsWidgets);
    });
  });
}
