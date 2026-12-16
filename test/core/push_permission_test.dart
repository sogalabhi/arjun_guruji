import 'package:arjun_guruji/core/notifications/push_permission.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeGateway implements PushPermissionGateway {
  PushPermission current;
  PushPermission onRequest;
  int requests = 0;
  int settingsOpened = 0;

  FakeGateway(this.current, {PushPermission? onRequest}) : onRequest = onRequest ?? current;

  @override
  Future<PushPermission> status() async => current;

  @override
  Future<PushPermission> request() async {
    requests++;
    current = onRequest;
    return current;
  }

  @override
  Future<void> openSettings() async => settingsOpened++;
}

void main() {
  final now = DateTime(2026, 12, 16, 12);

  group('shouldShowPermissionPrompt', () {
    bool ask({
      PushPermission status = PushPermission.denied,
      bool enabled = true,
      bool asked = false,
      DateTime? snoozedUntil,
    }) =>
        shouldShowPermissionPrompt(
          status: status,
          enabledInApp: enabled,
          osAskedBefore: asked,
          snoozedUntil: snoozedUntil,
          now: now,
        );

    test('asks when notifications are off and we have never asked', () {
      expect(ask(), isTrue);
      expect(ask(status: PushPermission.notDetermined), isTrue);
    });

    test('never when already allowed', () {
      expect(ask(status: PushPermission.granted), isFalse);
    });

    test('never when the user turned notifications off in the app', () {
      expect(ask(enabled: false), isFalse);
    });

    test('not after the system dialog was refused (only phone settings can help)', () {
      expect(ask(asked: true), isFalse);
    });

    test('not during the 30 day pause after "Not now"', () {
      expect(ask(snoozedUntil: now.add(const Duration(days: 1))), isFalse);
      expect(ask(snoozedUntil: now.subtract(const Duration(seconds: 1))), isTrue);
    });
  });

  test('later opens are asked sooner than the very first', () {
    expect(promptDelay(1), greaterThan(promptDelay(2)));
    expect(promptDelay(5), promptDelay(2));
  });

  group('PushPermissionService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      PushPermissionService.resetRunCount();
    });

    test('counts one open per run', () async {
      final s = PushPermissionService(gateway: FakeGateway(PushPermission.denied), now: () => now);
      expect(await s.registerAppOpen(), 1);
      expect(await s.registerAppOpen(), 1);
      PushPermissionService.resetRunCount();
      expect(await s.registerAppOpen(), 2);
    });

    test('"Not now" pauses the question for 30 days', () async {
      var clock = now;
      final s = PushPermissionService(gateway: FakeGateway(PushPermission.denied), now: () => clock);
      expect(await s.shouldPrompt(enabledInApp: true), isTrue);
      await s.snooze();
      expect(await s.shouldPrompt(enabledInApp: true), isFalse);
      clock = now.add(const Duration(days: 29));
      expect(await s.shouldPrompt(enabledInApp: true), isFalse);
      clock = now.add(const Duration(days: 31));
      expect(await s.shouldPrompt(enabledInApp: true), isTrue);
    });

    test('after the system dialog is refused we stop asking', () async {
      final gateway = FakeGateway(PushPermission.denied);
      final s = PushPermissionService(gateway: gateway, now: () => now);
      expect(await s.canAskSystem(), isTrue);
      expect(await s.request(), PushPermission.denied);
      expect(gateway.requests, 1);
      expect(await s.shouldPrompt(enabledInApp: true), isFalse);
      expect(await s.canAskSystem(), isFalse);
    });

    test('granted: nothing to ask', () async {
      final s = PushPermissionService(gateway: FakeGateway(PushPermission.granted), now: () => now);
      expect(await s.shouldPrompt(enabledInApp: true), isFalse);
      expect(await s.canAskSystem(), isFalse);
    });

    test('iOS style notDetermined can always be asked', () async {
      final s = PushPermissionService(gateway: FakeGateway(PushPermission.notDetermined), now: () => now);
      expect(await s.canAskSystem(), isTrue);
    });
  });
}
