import 'package:flutter/foundation.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:permission_handler/permission_handler.dart' as ph;
import 'package:shared_preferences/shared_preferences.dart';

enum PushPermission { granted, denied, notDetermined }

/// The operating system side of notification permission.
abstract class PushPermissionGateway {
  Future<PushPermission> status();

  /// Shows the system dialog (Android 13+ and iOS). If the system will not
  /// ask again, this returns the current status without a dialog.
  Future<PushPermission> request();

  /// Opens this app's page in the phone's settings.
  Future<void> openSettings();
}

PushPermission _fromFirebase(AuthorizationStatus s) {
  switch (s) {
    case AuthorizationStatus.authorized:
    case AuthorizationStatus.provisional:
      return PushPermission.granted;
    case AuthorizationStatus.denied:
      return PushPermission.denied;
    case AuthorizationStatus.notDetermined:
      return PushPermission.notDetermined;
  }
}

class FirebasePushPermissionGateway implements PushPermissionGateway {
  @override
  Future<PushPermission> status() async =>
      _fromFirebase((await FirebaseMessaging.instance.getNotificationSettings()).authorizationStatus);

  @override
  Future<PushPermission> request() async => _fromFirebase(
        (await FirebaseMessaging.instance.requestPermission(alert: true, badge: true, sound: true))
            .authorizationStatus,
      );

  @override
  Future<void> openSettings() async {
    await ph.openAppSettings();
  }
}

/// How long to leave the user alone after "Not now".
const Duration promptSnooze = Duration(days: 30);

/// Pure rule for the in-app "Get notified" explanation.
///
/// Asks only when notifications are off at the phone level, the user has not
/// switched them off in the app, the system dialog was not shown before (it
/// will not show a second time on most phones) and "Not now" was not chosen
/// recently.
bool shouldShowPermissionPrompt({
  required PushPermission status,
  required bool enabledInApp,
  required bool osAskedBefore,
  required DateTime? snoozedUntil,
  required DateTime now,
}) {
  if (status == PushPermission.granted) return false;
  if (!enabledInApp) return false;
  if (osAskedBefore && status == PushPermission.denied) return false;
  if (snoozedUntil != null && now.isBefore(snoozedUntil)) return false;
  return true;
}

/// How long Home should be visible before the explanation appears: soon on
/// later opens, a little longer on the very first so the user sees the app first.
Duration promptDelay(int appOpenCount) =>
    appOpenCount >= 2 ? const Duration(seconds: 2) : const Duration(seconds: 10);

/// Permission state plus what we remember about asking.
class PushPermissionService {
  static const _opensKey = 'push_prompt_open_count';
  static const _snoozeKey = 'push_prompt_snoozed_until_ms';
  static const _askedKey = 'push_prompt_os_asked';

  final PushPermissionGateway gateway;
  final DateTime Function() _now;

  static bool _countedThisRun = false;

  @visibleForTesting
  static void resetRunCount() => _countedThisRun = false;

  PushPermissionService({PushPermissionGateway? gateway, DateTime Function()? now})
      : gateway = gateway ?? FirebasePushPermissionGateway(),
        _now = now ?? DateTime.now;

  Future<PushPermission> status() => gateway.status();

  Future<void> openSettings() => gateway.openSettings();

  /// Counts this app open (once per run) and returns the total.
  Future<int> registerAppOpen() async {
    final prefs = await SharedPreferences.getInstance();
    var count = prefs.getInt(_opensKey) ?? 0;
    if (!_countedThisRun) {
      _countedThisRun = true;
      count++;
      await prefs.setInt(_opensKey, count);
    }
    return count;
  }

  /// Whether to show the explanation now.
  Future<bool> shouldPrompt({required bool enabledInApp}) async {
    final prefs = await SharedPreferences.getInstance();
    final snoozeMs = prefs.getInt(_snoozeKey);
    return shouldShowPermissionPrompt(
      status: await gateway.status(),
      enabledInApp: enabledInApp,
      osAskedBefore: prefs.getBool(_askedKey) ?? false,
      snoozedUntil: snoozeMs == null ? null : DateTime.fromMillisecondsSinceEpoch(snoozeMs),
      now: _now(),
    );
  }

  /// "Not now": stay quiet for [promptSnooze].
  Future<void> snooze() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_snoozeKey, _now().add(promptSnooze).millisecondsSinceEpoch);
  }

  /// Asks the system, and remembers that we did.
  Future<PushPermission> request() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_askedKey, true);
    return gateway.request();
  }

  /// Whether the system dialog can still appear: always on iOS before the
  /// first answer; on Android until it has been shown (and refused) once.
  Future<bool> canAskSystem() async {
    final prefs = await SharedPreferences.getInstance();
    final status = await gateway.status();
    if (status == PushPermission.granted) return false;
    if (status == PushPermission.notDetermined) return true;
    return !(prefs.getBool(_askedKey) ?? false);
  }
}
