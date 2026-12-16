import 'package:arjun_guruji/features/Notifications/domain/notification.dart';
import 'package:arjun_guruji/features/Notifications/domain/notification_logic.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers, on this phone, which announcements were read and which were
/// already shown as the Home popup.
class NotificationSeenStore {
  static const _readKey = 'notif_read_ids';
  static const _popupKey = 'notif_popup_shown_ids';
  static const _baselineKey = 'notif_baseline_ms';

  /// How far back announcements count as new on the very first run.
  static const firstRunWindow = Duration(days: 7);

  /// Ticks whenever something changed, so the Home badge can recount.
  final ValueNotifier<int> changes = ValueNotifier(0);

  final DateTime Function() _now;

  NotificationSeenStore({DateTime Function()? now}) : _now = now ?? DateTime.now;

  Future<NotificationSeen> load() async {
    final prefs = await SharedPreferences.getInstance();
    var baselineMs = prefs.getInt(_baselineKey);
    if (baselineMs == null) {
      baselineMs = _now().subtract(firstRunWindow).millisecondsSinceEpoch;
      await prefs.setInt(_baselineKey, baselineMs);
    }
    return NotificationSeen(
      readIds: (prefs.getStringList(_readKey) ?? const []).toSet(),
      popupShownIds: (prefs.getStringList(_popupKey) ?? const []).toSet(),
      baseline: DateTime.fromMillisecondsSinceEpoch(baselineMs),
    );
  }

  /// Marks these announcements read. [allKnownIds], when given, is the full
  /// current list: ids that no longer exist are forgotten.
  Future<void> markRead(Iterable<String> ids, {Iterable<String>? allKnownIds}) async {
    final prefs = await SharedPreferences.getInstance();
    final read = (prefs.getStringList(_readKey) ?? const []).toSet()..addAll(ids);
    if (allKnownIds != null) {
      final known = allKnownIds.toSet();
      read.retainWhere(known.contains);
    }
    await prefs.setStringList(_readKey, read.toList());
    changes.value++;
  }

  Future<void> markAllRead(Iterable<NotificationEntity> all) =>
      markRead(all.map((n) => n.id), allKnownIds: all.map((n) => n.id));

  Future<void> markPopupShown(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final shown = (prefs.getStringList(_popupKey) ?? const []).toSet()..add(id);
    await prefs.setStringList(_popupKey, shown.toList());
  }
}
