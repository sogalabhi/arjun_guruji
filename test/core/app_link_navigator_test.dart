import 'package:arjun_guruji/core/links/app_link_navigator.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/entity/category.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/repository/audio_repository.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/usecases/audio_usecase.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/audio_bloc.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/pages/audio_categories_page.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/pages/audio_list_page.dart';
import 'package:arjun_guruji/features/EventManagement/domain/entity/events.dart';
import 'package:arjun_guruji/features/EventManagement/domain/repository/events_repository.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/bloc/event_bloc.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/pages/event_details_page.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/pages/events_page.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/pages/series_page.dart';
import 'package:arjun_guruji/features/Notifications/data/notification_seen_store.dart';
import 'package:arjun_guruji/features/Notifications/domain/usecases/fetch_notifications_usecase.dart';
import 'package:arjun_guruji/features/Notifications/presentation/bloc/notification_bloc.dart';
import 'package:arjun_guruji/features/Notifications/presentation/pages/notifications_page.dart';
import 'package:arjun_guruji/features/Gallery/presentation/pages/gallery_page.dart';
import 'package:arjun_guruji/features/Search/presentation/pages/search_page.dart';
import 'package:arjun_guruji/injection_container.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/AudioPlayer/fakes.dart';
import '../features/events/event_fixtures.dart';
import '../features/notifications/fakes.dart';

class _EventsRepo implements EventsRepository {
  final List<EventEntity> events;
  _EventsRepo(this.events);

  @override
  Future<Either<String, List<EventEntity>>> getAllEvents() async => Right(events);

  @override
  Future<Either<String, void>> updateInterestedCount(
          {required String eventId, required bool increment}) async =>
      const Right(null);
}

class _AudioRepo implements AudioRepository {
  final List<CategoryEntity> categories;
  _AudioRepo(this.categories);

  @override
  Future<Either<String, List<CategoryEntity>>> fetchCategoriesWithAudios() async => Right(categories);
}

void main() {
  final now = DateTime.parse('2026-12-16T10:00:00+05:30');
  final events = [
    event('e1', '2026-12-20T09:00:00', null, 'Special homa'),
    event('f1', '2026-12-22T09:00:00', null, 'Day one', 'Simple', '', '', '', 'Navaratri 2026'),
    event('f2', '2026-12-23T09:00:00', null, 'Day two', 'Simple', '', '', '', 'Navaratri 2026'),
  ];

  final key = GlobalKey<NavigatorState>();
  late NotificationSeenStore store;
  late List<Uri> launched;
  late List<(String, int)> played;
  late CategoryEntity category;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    store = NotificationSeenStore(now: () => now);
    launched = [];
    played = [];
    category = fakeCategory(id: 'cat1', audios: [fakeTrack(1), fakeTrack(2)]);
    sl.reset();
    sl.registerFactory<EventBloc>(() => EventBloc(repository: _EventsRepo(events)));
    sl.registerFactory<NotificationBloc>(() => NotificationBloc(
        FetchNotificationsUseCase(FakeNotificationsRepository.list([notice('n1', now)]))));
    sl.registerSingleton<NotificationSeenStore>(store);
    sl.registerFactory<AudioBloc>(
        () => AudioBloc(fetchAudioUseCase: FetchAudioUseCase(_AudioRepo([category]))));
  });

  tearDown(() => sl.reset());

  AppLinkNavigator makeNavigator({bool eventsFail = false}) => AppLinkNavigator(
        navigatorKey: key,
        loadEvents: () async => eventsFail ? null : events,
        loadAudio: () async => [category],
        openUrl: (uri) async {
          launched.add(uri);
          return true;
        },
        playTrack: (context, c, index) => played.add((c.id, index)),
        seenStore: store,
        now: () => now,
      );

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final audioBloc = makeBloc(FakeAudioEngine(), MemoryBox());
    addTearDown(audioBloc.close);
    await tester.pumpWidget(BlocProvider.value(
      value: audioBloc,
      child: MaterialApp(navigatorKey: key, home: const Scaffold(body: Text('Home'))),
    ));
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  testWidgets('a tap before Home is ready waits, then opens Notifications', (tester) async {
    await pumpApp(tester);
    final nav = makeNavigator();

    await nav.handlePushTap({'notificationId': 'n1', 'link': ''});
    await settle(tester);
    expect(find.byType(NotificationsPage), findsNothing);

    nav.markReady();
    await settle(tester);
    expect(find.byType(NotificationsPage), findsOneWidget);
    expect((await store.load()).readIds, contains('n1'));
  });

  testWidgets('a push tap with an event link opens that event', (tester) async {
    await pumpApp(tester);
    final nav = makeNavigator()..markReady();

    await nav.handlePushTap({'link': 'https://arjunguruji.vercel.app/events/e1'});
    await settle(tester);

    expect(find.byType(EventDetailsPage), findsOneWidget);
    expect(find.text('Special homa'), findsWidgets);
    // The "Opening..." dialog is gone.
    expect(find.text('Opening...'), findsNothing);
  });

  testWidgets('an event link that matches no id opens the Events screen', (tester) async {
    await pumpApp(tester);
    final nav = makeNavigator();

    await nav.openLink('https://arjunguruji.vercel.app/events/a-readable-slug');
    await settle(tester);

    expect(find.byType(EventDetailsPage), findsNothing);
    expect(find.byType(EventsPage), findsOneWidget);
  });

  testWidgets('if programmes cannot be loaded the Events screen opens', (tester) async {
    await pumpApp(tester);
    final nav = makeNavigator(eventsFail: true);

    await nav.openLink('/events/e1');
    await settle(tester);

    expect(find.byType(EventsPage), findsOneWidget);
  });

  testWidgets('/events opens the Events screen', (tester) async {
    await pumpApp(tester);
    await makeNavigator().openLink('/events');
    await settle(tester);
    expect(find.byType(EventsPage), findsOneWidget);
  });

  testWidgets('a series link opens the series page, or Events if unknown', (tester) async {
    await pumpApp(tester);
    final nav = makeNavigator();

    await nav.openLink('/events/series/Navaratri%202026');
    await settle(tester);
    expect(find.byType(SeriesPage), findsOneWidget);

    key.currentState!.pop();
    await settle(tester);
    await nav.openLink('/events/series/Nothing');
    await settle(tester);
    expect(find.byType(SeriesPage), findsNothing);
    expect(find.byType(EventsPage), findsOneWidget);
  });

  testWidgets('audio links: categories, a category, a track', (tester) async {
    await pumpApp(tester);
    final nav = makeNavigator();

    await nav.openLink('https://arjunguruji.vercel.app/audio');
    await settle(tester);
    expect(find.byType(AudioCategoriesPage), findsOneWidget);
    key.currentState!.pop();
    await settle(tester);

    await nav.openLink('/audio/cat1');
    await settle(tester);
    expect(find.byType(AudioListPage), findsOneWidget);
    expect(played, isEmpty);
    key.currentState!.pop();
    await settle(tester);

    await nav.openLink('/audio/cat1/a2');
    await settle(tester);
    expect(find.byType(AudioListPage), findsOneWidget);
    expect(played, [('cat1', 1)]);
  });

  testWidgets('a gallery link opens the gallery', (tester) async {
    await pumpApp(tester);
    await makeNavigator().openLink('https://arjunguruji.vercel.app/gallery');
    await settle(tester);
    expect(find.byType(GalleryPage), findsOneWidget);
  });

  testWidgets('a search link opens Search with the words in the box', (tester) async {
    await pumpApp(tester);
    final nav = makeNavigator();
    await nav.openLink('https://arjunguruji.vercel.app/search?q=sai');
    await settle(tester);
    expect(find.byType(SearchPage), findsOneWidget);
    expect(find.text('sai'), findsOneWidget);
  });

  testWidgets('an unknown audio category opens the audio screen', (tester) async {
    await pumpApp(tester);
    await makeNavigator().openLink('/audio/missing');
    await settle(tester);
    expect(find.byType(AudioCategoriesPage), findsOneWidget);
  });

  testWidgets('other links go to the browser', (tester) async {
    await pumpApp(tester);
    await makeNavigator().openLink('https://www.youtube.com/watch?v=abc');
    expect(launched, [Uri.parse('https://www.youtube.com/watch?v=abc')]);
  });

  testWidgets('a link that cannot be opened says so', (tester) async {
    await pumpApp(tester);
    final nav = AppLinkNavigator(navigatorKey: key, openUrl: (_) async => false);
    await nav.openLink('https://example.com');
    await tester.pump();
    expect(find.text('Could not open the link.'), findsOneWidget);
  });

  testWidgets('openNotification marks it read and opens its link', (tester) async {
    await pumpApp(tester);
    final nav = makeNavigator();
    await nav.openNotification(notice('n9', now, link: 'https://example.com/x'));
    expect(launched, [Uri.parse('https://example.com/x')]);
    expect((await store.load()).readIds, contains('n9'));
  });

  testWidgets('openNotification without a link opens the Notifications page', (tester) async {
    await pumpApp(tester);
    await makeNavigator().openNotification(notice('n9', now));
    await settle(tester);
    expect(find.byType(NotificationsPage), findsOneWidget);
  });

  testWidgets('a website link opened in the app waits for Home, then opens the event by link name', (tester) async {
    await pumpApp(tester);
    final nav = makeNavigator();

    // The website's link name: title in English letters plus the date in India.
    await nav.handleIncomingLink(Uri.parse('https://arjunguruji.vercel.app/events/special-homa-2026-12-20'));
    await settle(tester);
    expect(find.byType(EventDetailsPage), findsNothing);

    nav.markReady();
    await settle(tester);
    expect(find.byType(EventDetailsPage), findsOneWidget);
    expect(find.text('Special homa'), findsWidgets);
  });

  testWidgets('website series and notices links open in the app', (tester) async {
    await pumpApp(tester);
    final nav = makeNavigator()..markReady();

    await nav.handleIncomingLink(Uri.parse('https://arjunguruji.vercel.app/events/series/navaratri-2026'));
    await settle(tester);
    expect(find.byType(SeriesPage), findsOneWidget);

    key.currentState!.pop();
    await settle(tester);
    await nav.handleIncomingLink(Uri.parse('https://arjunguruji.vercel.app/notices'));
    await settle(tester);
    expect(find.byType(NotificationsPage), findsOneWidget);
  });

  testWidgets('a website link the app has no screen for is ignored, not sent back to the browser', (tester) async {
    await pumpApp(tester);
    final nav = makeNavigator()..markReady();

    await nav.handleIncomingLink(Uri.parse('https://arjunguruji.vercel.app/books'));
    await settle(tester);
    expect(launched, isEmpty);
    expect(find.text('Home'), findsOneWidget);
  });
}
