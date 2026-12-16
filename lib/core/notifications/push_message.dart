import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';

/// A stable positive id for one announcement, so showing it again replaces
/// its own notification instead of the previous announcement's.
/// (FNV-1a, kept to 31 bits because Android ids are signed 32-bit.)
int stableNotificationId(String key) {
  var hash = 0x811c9dc5;
  for (final unit in key.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  return hash & 0x7FFFFFFF;
}

/// What to show as a local notification.
class LocalNotice {
  final int id;
  final String title;
  final String body;

  /// JSON of the message's data, handed back when the notification is tapped.
  final String payload;

  const LocalNotice({
    required this.id,
    required this.title,
    required this.body,
    required this.payload,
  });
}

/// Decides whether a message needs a local notification, and builds it.
///
/// Android shows a message that has a `notification` part by itself while the
/// app is in the background or closed, so showing it again would give two
/// copies. A local one is needed only for:
///  * messages in the foreground (Android shows nothing then), and
///  * data-only messages in the background (title and body come from `data`).
LocalNotice? localNoticeFor(RemoteMessage message, {required bool foreground}) {
  final hasNotificationPart = message.notification != null;
  if (!foreground && hasNotificationPart) return null;

  final title = message.notification?.title ?? message.data['title']?.toString();
  final body = message.notification?.body ?? message.data['body']?.toString();
  if ((title ?? '').trim().isEmpty && (body ?? '').trim().isEmpty) return null;

  final idKey = message.data['notificationId']?.toString().trim();
  final key = (idKey != null && idKey.isNotEmpty)
      ? idKey
      : (message.messageId ?? '${title ?? ''}|${body ?? ''}');

  final data = <String, dynamic>{...message.data};
  if (idKey != null && idKey.isNotEmpty) data['notificationId'] = idKey;

  return LocalNotice(
    id: stableNotificationId(key),
    title: (title ?? '').trim(),
    body: (body ?? '').trim(),
    payload: jsonEncode(data),
  );
}

/// The data map back out of a local notification's payload.
Map<String, dynamic> decodePayload(String? payload) {
  if (payload == null || payload.isEmpty) return {};
  try {
    final decoded = jsonDecode(payload);
    if (decoded is Map) return decoded.map((k, v) => MapEntry('$k', v));
  } catch (_) {}
  return {};
}
