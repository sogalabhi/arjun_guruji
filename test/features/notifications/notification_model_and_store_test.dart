import 'package:arjun_guruji/features/Notifications/data/model/notification_model.dart';
import 'package:arjun_guruji/features/Notifications/data/notification_seen_store.dart';
import 'package:arjun_guruji/features/Notifications/domain/notification.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('NotificationModel.fromFirestore', () {
    test('reads a full document', () {
      final m = NotificationModel.fromFirestore('d1', {
        'title': ' Hello ',
        'description': 'World',
        'dateTime': Timestamp.fromDate(DateTime.utc(2026, 12, 1, 10)),
        'image': 'https://x.org/a.jpg',
        'onTapLink': 'https://x.org/events/a',
        'isVisible': true,
      })!;
      expect(m.id, 'd1');
      expect(m.title, 'Hello');
      expect(m.image, 'https://x.org/a.jpg');
      expect(m.onTapLink, 'https://x.org/events/a');
      expect(m.dateTime.toUtc(), DateTime.utc(2026, 12, 1, 10));
    });

    test('blank image and link count as missing', () {
      final m = NotificationModel.fromFirestore('d1', {
        'title': 'T',
        'dateTime': Timestamp.fromDate(DateTime(2026, 12, 1)),
        'image': '  ',
        'onTapLink': '',
      })!;
      expect(m.image, isNull);
      expect(m.onTapLink, isNull);
      expect(m.description, '');
    });

    test('a document without a date is skipped, not fatal', () {
      expect(NotificationModel.fromFirestore('d1', {'title': 'T'}), isNull);
      expect(NotificationModel.fromFirestore('d1', {'title': 'T', 'dateTime': 5}), isNull);
    });
  });

  group('NotificationSeenStore', () {
    final now = DateTime(2026, 12, 16, 12);

    NotificationEntity note(String id) => NotificationEntity(
        id: id, title: id, description: '', dateTime: now);

    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('first run: baseline is 7 days back and is remembered', () async {
      final store = NotificationSeenStore(now: () => now);
      final seen = await store.load();
      expect(seen.baseline, now.subtract(const Duration(days: 7)));
      expect(seen.readIds, isEmpty);
      // A later load keeps the first baseline.
      final later = NotificationSeenStore(now: () => now.add(const Duration(days: 30)));
      expect((await later.load()).baseline, seen.baseline);
    });

    test('marking read persists and notifies', () async {
      final store = NotificationSeenStore(now: () => now);
      var ticks = 0;
      store.changes.addListener(() => ticks++);
      await store.markRead(['a', 'b']);
      expect((await store.load()).readIds, {'a', 'b'});
      expect(ticks, 1);
    });

    test('markAllRead forgets ids that no longer exist', () async {
      final store = NotificationSeenStore(now: () => now);
      await store.markRead(['gone', 'a']);
      await store.markAllRead([note('a'), note('b')]);
      expect((await store.load()).readIds, {'a', 'b'});
    });

    test('popup shown is remembered', () async {
      final store = NotificationSeenStore(now: () => now);
      await store.markPopupShown('a');
      await store.markPopupShown('b');
      expect((await store.load()).popupShownIds, {'a', 'b'});
    });
  });
}
