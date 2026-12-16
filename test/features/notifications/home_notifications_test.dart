import 'package:arjun_guruji/features/Home/presentation/widgets/notification_bell.dart';
import 'package:arjun_guruji/features/Home/presentation/widgets/notification_sheet.dart';
import 'package:arjun_guruji/features/Notifications/data/notification_seen_store.dart';
import 'package:arjun_guruji/features/Notifications/domain/usecases/fetch_notifications_usecase.dart';
import 'package:arjun_guruji/features/Notifications/presentation/bloc/notification_badge_cubit.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

void main() {
  final now = DateTime(2026, 12, 16, 15);

  group('NotificationBell', () {
    Future<void> pumpBell(WidgetTester tester, int count, [VoidCallback? onPressed]) =>
        tester.pumpWidget(MaterialApp(
          home: Scaffold(
            appBar: AppBar(actions: [NotificationBell(count: count, onPressed: onPressed ?? () {})]),
          ),
        ));

    testWidgets('no badge when nothing is new', (tester) async {
      await pumpBell(tester, 0);
      expect(find.text('0'), findsNothing);
      expect(find.bySemanticsLabel('Announcements'), findsOneWidget);
    });

    testWidgets('shows the real count', (tester) async {
      await pumpBell(tester, 3);
      expect(find.text('3'), findsOneWidget);
      expect(find.bySemanticsLabel('Announcements, 3 new'), findsOneWidget);
    });

    testWidgets('caps at 99+', (tester) async {
      await pumpBell(tester, 250);
      expect(find.text('99+'), findsOneWidget);
    });

    testWidgets('is tappable and at least 48 dp', (tester) async {
      var taps = 0;
      await pumpBell(tester, 2, () => taps++);
      final size = tester.getSize(find.byType(IconButton));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
      await tester.tap(find.byType(IconButton));
      expect(taps, 1);
    });
  });

  group('NotificationSheet', () {
    Future<void> openSheet(
      WidgetTester tester, {
      required List<String> log,
      String? image,
      String description = 'Programme details in large text.',
    }) async {
      tester.view.physicalSize = const Size(420, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showNotificationSheet(
                  context,
                  notice('a', now, title: 'Special homa', description: description, image: image),
                  onView: () => log.add('view'),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('shows title, description, View and Close', (tester) async {
      await openSheet(tester, log: []);
      expect(find.text('Special homa'), findsOneWidget);
      expect(find.text('Programme details in large text.'), findsOneWidget);
      expect(find.text('View'), findsOneWidget);
      expect(find.text('Close'), findsOneWidget);
      final description = tester.widget<Text>(find.text('Programme details in large text.'));
      expect(description.style!.fontSize, greaterThanOrEqualTo(16));
      expect(tester.getSize(find.widgetWithText(FilledButton, 'View')).height, greaterThanOrEqualTo(48));
      expect(tester.getSize(find.widgetWithText(OutlinedButton, 'Close')).height, greaterThanOrEqualTo(48));
    });

    testWidgets('View closes the sheet and opens the target', (tester) async {
      final log = <String>[];
      await openSheet(tester, log: log);
      await tester.tap(find.text('View'));
      await tester.pumpAndSettle();
      expect(log, ['view']);
      expect(find.text('Special homa'), findsNothing);
    });

    testWidgets('Close just closes', (tester) async {
      final log = <String>[];
      await openSheet(tester, log: log);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(log, isEmpty);
      expect(find.text('Special homa'), findsNothing);
    });

    testWidgets('with a photo it is shown above the title', (tester) async {
      await openSheet(tester, log: [], image: 'https://example.com/a.jpg');
      expect(find.byType(Image), findsOneWidget);
      expect(tester.getTopLeft(find.byType(Image)).dy,
          lessThan(tester.getTopLeft(find.text('Special homa')).dy));
    });

    testWidgets('a long description scrolls instead of overflowing', (tester) async {
      await openSheet(tester, log: [], description: List.filled(80, 'A long line of text.').join(' '));
      expect(tester.takeException(), isNull);
      expect(find.text('Close'), findsOneWidget);
    });
  });

  group('NotificationBadgeCubit', () {
    late NotificationSeenStore store;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      store = NotificationSeenStore(now: () => now);
    });

    NotificationBadgeCubit cubit(FakeNotificationsRepository repo) =>
        NotificationBadgeCubit(FetchNotificationsUseCase(repo), store, now: () => now);

    test('counts unread and offers the newest recent one as popup', () async {
      final c = cubit(FakeNotificationsRepository.list([
        notice('a', now.subtract(const Duration(hours: 1))),
        notice('b', now.subtract(const Duration(days: 2))),
        notice('c', now.subtract(const Duration(days: 30))),
      ]));
      await c.refresh(offerPopup: true);
      expect(c.state.unread, 2); // 'c' is older than the first-run window
      expect(c.state.popup?.id, 'a');
      await c.close();
    });

    test('popup is offered once: after popupShown it is gone for good', () async {
      final repo = FakeNotificationsRepository.list([notice('a', now.subtract(const Duration(hours: 1)))]);
      final c = cubit(repo);
      await c.refresh(offerPopup: true);
      await c.popupShown(c.state.popup!);
      expect(c.state.popup, isNull);
      expect(c.state.unread, 1);
      final again = cubit(repo);
      await again.refresh(offerPopup: true);
      expect(again.state.popup, isNull);
      expect(again.state.unread, 1);
      await c.close();
      await again.close();
    });

    test('no popup for something already read', () async {
      await store.markRead(['a']);
      final c = cubit(FakeNotificationsRepository.list([notice('a', now.subtract(const Duration(hours: 1)))]));
      await c.refresh(offerPopup: true);
      expect(c.state.popup, isNull);
      expect(c.state.unread, 0);
      await c.close();
    });

    test('no popup for something older than 7 days', () async {
      final fresh = NotificationSeenStore(now: () => now.subtract(const Duration(days: 30)));
      await fresh.load(); // first run a month ago: everything since counts as new
      final c = NotificationBadgeCubit(
        FetchNotificationsUseCase(
            FakeNotificationsRepository.list([notice('old', now.subtract(const Duration(days: 9)))])),
        fresh,
        now: () => now,
      );
      await c.refresh(offerPopup: true);
      expect(c.state.unread, 1);
      expect(c.state.popup, isNull);
      await c.close();
    });

    test('refresh without offerPopup never offers one', () async {
      final c = cubit(FakeNotificationsRepository.list([notice('a', now.subtract(const Duration(hours: 1)))]));
      await c.refresh();
      expect(c.state.unread, 1);
      expect(c.state.popup, isNull);
      await c.close();
    });

    test('reading on the Notifications page clears the badge', () async {
      final list = [
        notice('a', now.subtract(const Duration(hours: 1))),
        notice('b', now.subtract(const Duration(hours: 5))),
      ];
      final c = cubit(FakeNotificationsRepository.list(list));
      await c.refresh();
      expect(c.state.unread, 2);
      await store.markAllRead(list);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(c.state.unread, 0);
      await c.close();
    });

    test('a failed fetch leaves the badge as it was, with no error', () async {
      final c = cubit(FakeNotificationsRepository([const Left('boom')]));
      await c.refresh(offerPopup: true);
      expect(c.state.unread, 0);
      expect(c.state.popup, isNull);
      await c.close();
    });
  });
}
