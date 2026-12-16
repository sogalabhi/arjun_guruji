import 'package:arjun_guruji/features/Gallery/presentation/pages/full_page_viewer_page.dart';
import 'package:arjun_guruji/features/Notifications/data/notification_seen_store.dart';
import 'package:arjun_guruji/features/Notifications/domain/usecases/fetch_notifications_usecase.dart';
import 'package:arjun_guruji/features/Notifications/presentation/bloc/notification_bloc.dart';
import 'package:arjun_guruji/features/Notifications/presentation/pages/notifications_page.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

void main() {
  // Wednesday 16 Dec 2026, 15:00.
  final now = DateTime(2026, 12, 16, 15);
  late NotificationSeenStore store;
  late List<String> opened;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    store = NotificationSeenStore(now: () => now);
    opened = [];
  });

  Future<void> pumpPage(WidgetTester tester, FakeNotificationsRepository repo) async {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final bloc = NotificationBloc(FetchNotificationsUseCase(repo));
    addTearDown(bloc.close);
    await tester.pumpWidget(MaterialApp(
      home: NotificationsPage(
        bloc: bloc,
        store: store,
        clock: () => now,
        openLink: (link) async => opened.add(link),
      ),
    ));
    await tester.pump(); // loading
    await tester.pump(); // loaded
    await tester.pump();
  }

  final sample = [
    notice('t', now.subtract(const Duration(hours: 2)),
        title: 'Today notice', link: 'https://arjunguruji.vercel.app/events/e1'),
    notice('y', DateTime(2026, 12, 15, 20), title: 'Yesterday notice'),
    notice('w', DateTime(2026, 12, 12, 9), title: 'Week notice', link: 'https://youtu.be/abc'),
    notice('e', DateTime(2026, 10, 3, 9), title: 'Old notice'),
  ];

  testWidgets('groups into Today / This week / Earlier with relative times', (tester) async {
    await pumpPage(tester, FakeNotificationsRepository.list(sample));

    expect(find.text('Today'), findsOneWidget);
    expect(find.text('This week'), findsOneWidget);
    expect(find.text('Earlier'), findsOneWidget);
    // Order on screen: Today before This week before Earlier.
    final todayY = tester.getTopLeft(find.text('Today')).dy;
    final weekY = tester.getTopLeft(find.text('This week')).dy;
    final earlierY = tester.getTopLeft(find.text('Earlier')).dy;
    expect(todayY, lessThan(weekY));
    expect(weekY, lessThan(earlierY));

    expect(find.text('2 hours ago'), findsOneWidget);
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('12 Dec 2026'), findsOneWidget);
    expect(find.text('3 Oct 2026'), findsOneWidget);
    expect(find.text('Today notice'), findsOneWidget);
    expect(find.text('Old notice'), findsOneWidget);
  });

  testWidgets('unread ones are marked New, then everything is marked read', (tester) async {
    final seenBefore = await store.load();
    await store.markRead(['y']); // the user has already read one
    expect(seenBefore.readIds, isEmpty);

    await pumpPage(tester, FakeNotificationsRepository.list(sample));
    await tester.pump();

    // Today, week: new. Yesterday: read. Earlier (before baseline): not new.
    expect(find.byKey(const ValueKey('unread-dot')), findsNWidgets(2));
    expect(find.text('New'), findsNWidgets(2));

    final after = await store.load();
    expect(after.readIds, {'t', 'y', 'w', 'e'});
  });

  testWidgets('Open button and tapping the card open the link; no link, no button', (tester) async {
    await pumpPage(tester, FakeNotificationsRepository.list(sample));

    expect(find.widgetWithText(FilledButton, 'Open'), findsNWidgets(2));

    await tester.tap(find.widgetWithText(FilledButton, 'Open').first);
    await tester.pump();
    expect(opened, ['https://arjunguruji.vercel.app/events/e1']);

    await tester.tap(find.text('Week notice'));
    await tester.pump();
    expect(opened.last, 'https://youtu.be/abc');

    await tester.tap(find.text('Yesterday notice'));
    await tester.pump();
    expect(opened.length, 2);
  });

  testWidgets('Open buttons are at least 48 dp tall', (tester) async {
    await pumpPage(tester, FakeNotificationsRepository.list(sample));
    final size = tester.getSize(find.widgetWithText(FilledButton, 'Open').first);
    expect(size.height, greaterThanOrEqualTo(48));
  });

  testWidgets('empty list says No announcements yet', (tester) async {
    await pumpPage(tester, FakeNotificationsRepository.list([]));
    expect(find.text('No announcements yet'), findsOneWidget);
    expect(find.byType(Card), findsNothing);
  });

  testWidgets('error shows a friendly message and Try again loads the list', (tester) async {
    final repo = FakeNotificationsRepository([
      const Left('Failed to fetch notifications: [cloud_firestore/unavailable] boom'),
      Right(sample),
    ]);
    await pumpPage(tester, repo);

    expect(find.text("Couldn't load announcements. Check your internet and try again."), findsOneWidget);
    expect(find.textContaining('boom'), findsNothing);
    expect(find.textContaining('cloud_firestore'), findsNothing);
    expect(find.text('Try again'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump();
    await tester.pump();

    expect(find.text('Today notice'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    expect(repo.fetches, 2);
  });

  testWidgets('pull to refresh fetches again and keeps the list', (tester) async {
    final repo = FakeNotificationsRepository.list(sample);
    await pumpPage(tester, repo);
    expect(repo.fetches, 1);

    await tester.drag(find.byType(ListView), const Offset(0, 400));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(repo.fetches, 2);
    expect(find.text('Today notice'), findsOneWidget);
  });

  testWidgets('a failed refresh keeps the old list and says so', (tester) async {
    final repo = FakeNotificationsRepository([Right(sample), const Left('x')]);
    await pumpPage(tester, repo);

    await tester.drag(find.byType(ListView), const Offset(0, 400));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(find.text('Today notice'), findsOneWidget);
    expect(find.text("Couldn't refresh. Showing the last list."), findsOneWidget);
  });

  testWidgets('tapping a photo opens it full screen', (tester) async {
    final withPhoto = [
      notice('p', now.subtract(const Duration(hours: 1)),
          title: 'Photo notice', image: 'https://example.com/a.jpg'),
    ];
    await pumpPage(tester, FakeNotificationsRepository.list(withPhoto));

    expect(find.text('Enlarge'), findsOneWidget);
    await tester.tap(find.text('Enlarge'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(FullScreenImageViewer), findsOneWidget);
  });
}
