import 'dart:async';

import 'package:arjun_guruji/core/panchang/panchang_engine.dart';
import 'package:arjun_guruji/features/EventManagement/domain/entity/events.dart';
import 'package:arjun_guruji/features/Home/presentation/widgets/today_card.dart';
import 'package:arjun_guruji/features/Panchang/data/panchang_loader.dart';
import 'package:arjun_guruji/features/Panchang/presentation/pages/panchang_page.dart';
import 'package:arjun_guruji/features/Settings/domain/usecases/get_settings_usecase.dart';
import 'package:arjun_guruji/features/Settings/domain/usecases/save_settings_usecase.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../events/event_fixtures.dart';

class _FakeGet implements GetSettingsUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeSave implements SaveSettingsUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Future<PanchangDay?> realPanchang(String key, String city, {bool detailed = false}) async =>
    PanchangEngine.getForKey(key, city, detailed: detailed);

void main() {
  // Saturday 10 October 2026, 10:00 IST: Amavasya, ending at 9:19 PM.
  final now = ist('2026-10-10T10:00:00');

  Future<void> pump(
    WidgetTester tester, {
    TodayEventsLoader? events,
    PanchangLoader? panchang,
    bool withBloc = false,
    bool reduceMotion = true,
  }) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const SizedBox()); // a fresh card each time
    final card = TodayCard(now: () => now, loadEvents: events ?? () async => <EventEntity>[], loadPanchang: panchang ?? realPanchang);
    final app = MaterialApp(
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion), child: child!),
      home: Scaffold(body: card),
    );
    await tester.pumpWidget(withBloc
        ? BlocProvider<SettingsBloc>(
            create: (_) => SettingsBloc(getSettingsUseCase: _FakeGet(), saveSettingsUseCase: _FakeSave()),
            child: app,
          )
        : app);
  }

  testWidgets('date line, city and the Panchanga in sankalpa order with the tithi end time', (tester) async {
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Saturday, 10 October · IST'), findsOneWidget);
    expect(find.text('Mysore'), findsOneWidget);
    expect(
      find.textContaining('ಪರಾಭವ, ದಕ್ಷಿಣಾಯನ, ವರ್ಷ, ಭಾದ್ರಪದ, ಕೃಷ್ಣ, ಅಮಾವಾಸ್ಯೆ (9:19 PM ವರೆಗೆ), ಶನಿವಾರ', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Panchang'), findsOneWidget);
  });

  testWidgets('says "tomorrow" in Kannada when the tithi ends after midnight', (tester) async {
    // 9 October: Chaturdashi ends at 21:36, but 4 Oct Navami ends at 03:54 the next day.
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final tuesday = ist('2026-10-04T10:00:00');
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: TodayCard(now: () => tuesday, loadEvents: () async => <EventEntity>[], loadPanchang: realPanchang)),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('ನಾಳೆ 3:54 AM ವರೆಗೆ', findRichText: true), findsOneWidget);
  });

  testWidgets('a programme running now: Happening now, until its end time, and more count', (tester) async {
    await pump(tester, events: () async => [
          event('running', '2026-10-10T09:00:00', '2026-10-10T13:00:00', 'ಶ್ರೀ ಹೋಮ'),
          event('second', '2026-10-10T09:30:00', '2026-10-10T11:00:00', 'ಭಜನೆ'),
        ]);
    await tester.pumpAndSettle();
    expect(find.text('Happening now'), findsOneWidget);
    expect(find.text('ಶ್ರೀ ಹೋಮ'), findsOneWidget);
    expect(find.text('Until 1:00 PM'), findsOneWidget);
    expect(find.text('+1 more happening now'), findsOneWidget);
    expect(find.text('Details'), findsOneWidget);
  });

  testWidgets('the Happening now dot pulses, and stays steady when the phone asks for less motion', (tester) async {
    final running = [event('running', '2026-10-10T09:00:00', '2026-10-10T13:00:00', 'Homa')];
    Future<double> dotOpacity() async {
      await tester.pump(const Duration(milliseconds: 700));
      return tester.widget<FadeTransition>(find.byType(FadeTransition).last).opacity.value;
    }

    await pump(tester, events: () async => running, reduceMotion: false);
    await tester.pump();
    await tester.pump();
    final a = await dotOpacity();
    final b = await dotOpacity();
    expect(a, isNot(b));
    await pump(tester, events: () async => running);
    await tester.pumpAndSettle();
    expect(tester.widget<FadeTransition>(find.byType(FadeTransition).last).opacity.value, 1);
  });

  testWidgets("today's programme, the next programme and weekly wording", (tester) async {
    await pump(tester, events: () async => [event('tonight', '2026-10-10T18:00:00', '2026-10-10T19:00:00', 'Evening arati')]);
    await tester.pumpAndSettle();
    expect(find.text("Today's programme"), findsOneWidget);
    expect(find.text('Today · 6:00 PM'), findsOneWidget);

    await pump(tester, events: () async => [weekly('Thursday bhajan', 'Thursday')]);
    await tester.pumpAndSettle();
    expect(find.text('Next programme'), findsOneWidget);
    expect(find.text('Thu 15 Oct · Weekly'), findsOneWidget);

    await pump(tester, events: () async => [event('later', '2026-10-17T09:00:00', '2026-10-18T11:00:00', 'Utsava')]);
    await tester.pumpAndSettle();
    expect(find.text('Sat 17 Oct – Sun 18 Oct'), findsOneWidget);
  });

  testWidgets('nothing coming up says so', (tester) async {
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.text('No upcoming programmes announced yet.'), findsOneWidget);
  });

  testWidgets('each side has its own skeleton, error and Try again', (tester) async {
    final events = Completer<List<EventEntity>?>();
    var panchangCalls = 0;
    await pump(
      tester,
      events: () => events.future,
      panchang: (k, c, {bool detailed = false}) async {
        panchangCalls++;
        return panchangCalls == 1 ? null : PanchangEngine.getForKey(k, c);
      },
    );
    await tester.pumpAndSettle();
    // Panchang failed already; the programme side is still loading.
    expect(find.text('Could not load Panchang.'), findsOneWidget);
    expect(find.bySemanticsLabel('Loading next programme'), findsOneWidget);
    events.complete(null);
    await tester.pumpAndSettle();
    expect(find.text('Could not load the next programme.'), findsOneWidget);
    expect(find.text('Try again'), findsNWidgets(2));
    await tester.tap(find.text('Try again').first);
    await tester.pumpAndSettle();
    expect(find.text('Could not load Panchang.'), findsNothing);
    expect(find.text('Could not load the next programme.'), findsOneWidget);
    expect(find.textContaining('ಪರಾಭವ', findRichText: true), findsOneWidget);
  });

  testWidgets('the Panchang link opens the Panchang page', (tester) async {
    panchangInlineForTests = true;
    addTearDown(() => panchangInlineForTests = false);
    await pump(tester, withBloc: true);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Panchang'));
    await tester.pumpAndSettle();
    expect(find.byType(PanchangPage), findsOneWidget);
  });
}
