import 'dart:async';

import 'package:arjun_guruji/core/links/app_link_navigator.dart';
import 'package:arjun_guruji/core/notifications/push_message.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// The channel for announcements. The Cloud Function names it too, and the
/// manifest's default channel is the same one.
const String announcementsChannelId = 'announcements';
const String announcementsChannelName = 'Announcements';
const String announcementsChannelDescription =
    'Programmes, events and notices from Arjun Guruji.';

/// The channel the app used before this one. Removed so it does not linger in
/// the phone's notification settings.
const String _oldChannelId = 'your_channel_id';

const AndroidNotificationChannel announcementsChannel = AndroidNotificationChannel(
  announcementsChannelId,
  announcementsChannelName,
  description: announcementsChannelDescription,
  importance: Importance.high,
);

final FlutterLocalNotificationsPlugin _local = FlutterLocalNotificationsPlugin();

bool get _isAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

Future<void> _initLocal({DidReceiveNotificationResponseCallback? onTap}) async {
  const settings = InitializationSettings(
    // res/drawable/ic_stat_notify.xml: a white diya for the status bar.
    android: AndroidInitializationSettings('ic_stat_notify'),
  );
  await _local.initialize(settings, onDidReceiveNotificationResponse: onTap);
  final android = _local.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  await android?.createNotificationChannel(announcementsChannel);
}

Future<void> _show(LocalNotice notice) {
  const details = NotificationDetails(
    android: AndroidNotificationDetails(
      announcementsChannelId,
      announcementsChannelName,
      channelDescription: announcementsChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_stat_notify',
      color: Color(0xFFFFA000),
      styleInformation: BigTextStyleInformation(''),
    ),
  );
  return _local.show(notice.id, notice.title, notice.body, details, payload: notice.payload);
}

/// Runs when a message arrives and the app is in the background or closed.
/// Messages with a notification part are shown by Android itself, so only
/// data-only ones are shown here.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (!_isAndroid) return;
  final notice = localNoticeFor(message, foreground: false);
  if (notice == null) return;
  await _initLocal();
  await _show(notice);
}

/// Push messages: channel, foreground display, and taps.
class PushService {
  final AppLinkNavigator _links;

  /// Ticks when a message arrives while the app is open, so Home can refresh
  /// its badge.
  static final ValueNotifier<int> foregroundMessages = ValueNotifier(0);

  PushService(this._links);

  /// Call once at start-up, after Firebase is initialised. Does not ask for
  /// permission (that happens later, in a screen the user can see).
  Future<void> init() async {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    if (_isAndroid) {
      await _initLocal(onTap: (response) => _links.handlePushTap(decodePayload(response.payload)));
      await _local
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.deleteNotificationChannel(_oldChannelId);
    } else {
      // iOS: let the system show messages that arrive in the foreground.
      await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
    }

    FirebaseMessaging.onMessage.listen((message) {
      foregroundMessages.value++;
      if (!_isAndroid) return;
      final notice = localNoticeFor(message, foreground: true);
      if (notice != null) _show(notice);
    });

    // The app was in the background and a notification was tapped.
    FirebaseMessaging.onMessageOpenedApp.listen((message) => _links.handlePushTap(message.data));
  }

  /// The app was closed and a notification started it. Call after the first
  /// frame; the tap waits until Home is on screen.
  Future<void> handleLaunch() async {
    try {
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) {
        await _links.handlePushTap(initial.data);
        return;
      }
      if (_isAndroid) {
        final details = await _local.getNotificationAppLaunchDetails();
        if (details?.didNotificationLaunchApp ?? false) {
          await _links.handlePushTap(decodePayload(details!.notificationResponse?.payload));
        }
      }
    } catch (e) {
      debugPrint('Could not read the launch notification: $e');
    }
  }
}
