import 'package:arjun_guruji/features/Notifications/domain/notification.dart';
import 'package:arjun_guruji/features/Notifications/domain/notification_logic.dart';
import 'package:flutter_test/flutter_test.dart';

NotificationEntity note(String id, DateTime when, {String? link}) => NotificationEntity(
      id: id,
      title: 'Title $id',
      description: 'Description $id',
      dateTime: when,
      onTapLink: link,
    );

void main() {
  // Wednesday 16 Dec 2026, 15:00 local time.
  final now = DateTime(2026, 12, 16, 15);
  final longAgo = DateTime(2020);

  NotificationSeen seen({
    Set<String> read = const {},
    Set<String> popup = const {},
    DateTime? baseline,
  }) =>
      NotificationSeen(readIds: read, popupShownIds: popup, baseline: baseline ?? longAgo);

  group('unread', () {
    final a = note('a', now.subtract(const Duration(hours: 1)));
    final b = note('b', now.subtract(const Duration(days: 2)));
    final c = note('c', now.subtract(const Duration(days: 20)));

    test('everything is unread at first', () {
      expect(unreadCount([a, b, c], seen()), 3);
    });

    test('read ones do not count', () {
      expect(unreadCount([a, b, c], seen(read: {'a', 'c'})), 1);
      expect(unreadOf([a, b, c], seen(read: {'a', 'c'})).single.id, 'b');
    });

    test('nothing older than the baseline counts', () {
      final baseline = now.subtract(const Duration(days: 7));
      expect(unreadCount([a, b, c], seen(baseline: baseline)), 2);
    });

    test('an empty list has no unread', () {
      expect(unreadCount(const [], seen()), 0);
    });
  });

  group('popup eligibility', () {
    test('a recent unread announcement is offered', () {
      final n = note('a', now.subtract(const Duration(days: 1)));
      expect(popupCandidate([n], seen(), now)?.id, 'a');
    });

    test('the newest eligible one wins', () {
      final older = note('old', now.subtract(const Duration(days: 3)));
      final newer = note('new', now.subtract(const Duration(hours: 2)));
      expect(popupCandidate([older, newer], seen(), now)?.id, 'new');
    });

    test('older than 7 days is not offered', () {
      final n = note('a', now.subtract(const Duration(days: 8)));
      expect(popupCandidate([n], seen(), now), isNull);
    });

    test('exactly 7 days is still offered', () {
      final n = note('a', now.subtract(const Duration(days: 7)));
      expect(popupCandidate([n], seen(), now)?.id, 'a');
    });

    test('a read announcement is not offered', () {
      final n = note('a', now.subtract(const Duration(hours: 3)));
      expect(popupCandidate([n], seen(read: {'a'}), now), isNull);
    });

    test('one already shown is not offered again, the next one is', () {
      final shown = note('shown', now.subtract(const Duration(hours: 1)));
      final other = note('other', now.subtract(const Duration(days: 2)));
      expect(popupCandidate([shown], seen(popup: {'shown'}), now), isNull);
      expect(popupCandidate([shown, other], seen(popup: {'shown'}), now)?.id, 'other');
    });

    test('nothing before the first-run baseline', () {
      final n = note('a', now.subtract(const Duration(days: 3)));
      final baseline = now.subtract(const Duration(days: 1));
      expect(popupCandidate([n], seen(baseline: baseline), now), isNull);
    });

    test('no announcements, no popup', () {
      expect(popupCandidate(const [], seen(), now), isNull);
    });
  });

  group('grouping', () {
    test('Today, This week and Earlier, newest first', () {
      final t1 = note('t1', DateTime(2026, 12, 16, 9));
      final t2 = note('t2', DateTime(2026, 12, 16, 14));
      final y = note('y', DateTime(2026, 12, 15, 20));
      final w = note('w', DateTime(2026, 12, 10, 8)); // 6 days ago
      final e1 = note('e1', DateTime(2026, 12, 9, 8)); // 7 days ago
      final e2 = note('e2', DateTime(2026, 6, 1));

      final groups = groupNotifications([e2, t1, w, y, e1, t2], now);
      expect(groups.map((g) => g.label), [groupToday, groupThisWeek, groupEarlier]);
      expect(groups[0].items.map((n) => n.id), ['t2', 't1']);
      expect(groups[1].items.map((n) => n.id), ['y', 'w']);
      expect(groups[2].items.map((n) => n.id), ['e1', 'e2']);
    });

    test('empty groups are left out', () {
      final groups = groupNotifications([note('e', DateTime(2026, 1, 1))], now);
      expect(groups.map((g) => g.label), [groupEarlier]);
      expect(groupNotifications(const [], now), isEmpty);
    });

    test('today is the calendar day, not the last 24 hours', () {
      final late = DateTime(2026, 12, 15, 23, 30); // 15.5 hours ago, but yesterday
      expect(groupNotifications([note('x', late)], now).single.label, groupThisWeek);
    });

    test('a future date counts as Today', () {
      final future = note('f', DateTime(2026, 12, 20));
      expect(groupNotifications([future], now).single.label, groupToday);
    });
  });

  group('relative time', () {
    test('just now', () {
      expect(relativeTime(now.subtract(const Duration(seconds: 20)), now), 'Just now');
      expect(relativeTime(now.add(const Duration(hours: 5)), now), 'Just now');
    });

    test('minutes', () {
      expect(relativeTime(now.subtract(const Duration(minutes: 1)), now), '1 minute ago');
      expect(relativeTime(now.subtract(const Duration(minutes: 45)), now), '45 minutes ago');
    });

    test('hours', () {
      expect(relativeTime(now.subtract(const Duration(hours: 1)), now), '1 hour ago');
      expect(relativeTime(now.subtract(const Duration(hours: 2, minutes: 30)), now), '2 hours ago');
    });

    test('yesterday is the previous calendar day', () {
      expect(relativeTime(DateTime(2026, 12, 15, 23, 59), now), 'Yesterday');
      expect(relativeTime(DateTime(2026, 12, 15, 0, 1), now), 'Yesterday');
    });

    test('earlier days are a date', () {
      expect(relativeTime(DateTime(2026, 12, 14, 10), now), '14 Dec 2026');
      expect(relativeTime(DateTime(2025, 1, 5), now), '5 Jan 2025');
    });

    test('early morning is still "hours ago" for last night after midnight', () {
      final early = DateTime(2026, 12, 16, 0, 10);
      expect(relativeTime(early, now), '14 hours ago');
    });
  });
}
