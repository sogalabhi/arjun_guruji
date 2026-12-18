import 'package:arjun_guruji/core/i18n/tr.dart';

import 'notification.dart';

/// What the app remembers about announcements the user has dealt with.
class NotificationSeen {
  /// Announcements the user has seen on the Notifications page (or opened).
  final Set<String> readIds;

  /// Announcements already shown once as the Home popup.
  final Set<String> popupShownIds;

  /// Older announcements than this are never "new" (so a fresh install does
  /// not show a badge for the whole history).
  final DateTime baseline;

  const NotificationSeen({
    this.readIds = const {},
    this.popupShownIds = const {},
    required this.baseline,
  });
}

/// How long an announcement stays eligible for the Home popup.
const Duration popupMaxAge = Duration(days: 7);

/// New to this user: not read, and not older than the baseline.
bool isUnread(NotificationEntity n, NotificationSeen seen) =>
    !seen.readIds.contains(n.id) && n.dateTime.isAfter(seen.baseline);

List<NotificationEntity> unreadOf(
        Iterable<NotificationEntity> all, NotificationSeen seen) =>
    all.where((n) => isUnread(n, seen)).toList();

int unreadCount(Iterable<NotificationEntity> all, NotificationSeen seen) =>
    unreadOf(all, seen).length;

/// The announcement to show as the Home popup, or null. It must be recent
/// (within [popupMaxAge]), unread and not shown as a popup before. The newest
/// such announcement wins.
NotificationEntity? popupCandidate(
  Iterable<NotificationEntity> all,
  NotificationSeen seen,
  DateTime now,
) {
  NotificationEntity? best;
  for (final n in all) {
    if (!isUnread(n, seen)) continue;
    if (seen.popupShownIds.contains(n.id)) continue;
    if (now.difference(n.dateTime) > popupMaxAge) continue;
    if (best == null || n.dateTime.isAfter(best.dateTime)) best = n;
  }
  return best;
}

/// One heading and its announcements.
class NotificationGroup {
  final String label;
  final List<NotificationEntity> items;
  const NotificationGroup(this.label, this.items);
}

const groupToday = 'Today';
const groupThisWeek = 'This week';
const groupEarlier = 'Earlier';

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Whole calendar days from [d] to [now] (negative for the future).
int _daysAgo(DateTime d, DateTime now) =>
    _day(now).difference(_day(d)).inDays;

/// Newest first, grouped as Today / This week (the 6 days before today) /
/// Earlier. Empty groups are left out. Dates in the future count as Today.
List<NotificationGroup> groupNotifications(
  Iterable<NotificationEntity> all,
  DateTime now,
) {
  final sorted = all.toList()..sort((a, b) => b.dateTime.compareTo(a.dateTime));
  final today = <NotificationEntity>[];
  final week = <NotificationEntity>[];
  final earlier = <NotificationEntity>[];
  for (final n in sorted) {
    final days = _daysAgo(n.dateTime, now);
    if (days <= 0) {
      today.add(n);
    } else if (days < 7) {
      week.add(n);
    } else {
      earlier.add(n);
    }
  }
  return [
    if (today.isNotEmpty) NotificationGroup(groupToday, today),
    if (week.isNotEmpty) NotificationGroup(groupThisWeek, week),
    if (earlier.isNotEmpty) NotificationGroup(groupEarlier, earlier),
  ];
}

/// The heading for a group made by [groupNotifications], in the app language.
String groupTitle(String label, Tr tr) => switch (label) {
      groupToday => tr('notices.group.today'),
      groupThisWeek => tr('notices.group.week'),
      groupEarlier => tr('notices.group.earlier'),
      _ => label,
    };

/// "12 Dec 2026" / "12 ಡಿಸೆಂ 2026".
String formatNoticeDate(DateTime d, [Tr tr = Tr.en]) =>
    '${d.day} ${tr('date.month.short.${_monthKeys[d.month - 1]}')} ${d.year}';

const _monthKeys = ['jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec'];

/// "Just now", "5 minutes ago", "2 hours ago", "Yesterday", then a date.
String relativeTime(DateTime when, DateTime now, [Tr tr = Tr.en]) {
  final days = _daysAgo(when, now);
  if (days < 0) return tr('time.justNow');
  if (days == 0) {
    final diff = now.difference(when);
    if (diff.inMinutes < 1) return tr('time.justNow');
    if (diff.inMinutes < 60) return tr.plural('time.minutesAgo', diff.inMinutes);
    return tr.plural('time.hoursAgo', diff.inHours);
  }
  if (days == 1) return tr('time.yesterday');
  return formatNoticeDate(when, tr);
}
