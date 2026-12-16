import 'dart:convert';

import 'package:arjun_guruji/core/notifications/push_message.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';

RemoteMessage msg({
  String? title,
  String? body,
  Map<String, dynamic> data = const {},
  String? messageId,
}) =>
    RemoteMessage(
      messageId: messageId,
      data: data,
      notification: (title != null || body != null)
          ? RemoteNotification(title: title, body: body)
          : null,
    );

void main() {
  group('stableNotificationId', () {
    test('the same key always gives the same id', () {
      expect(stableNotificationId('abc'), stableNotificationId('abc'));
    });

    test('different announcements get different ids', () {
      final ids = {for (final k in ['a', 'b', 'c', 'doc1', 'doc2', 'Navaratri']) stableNotificationId(k)};
      expect(ids.length, 6);
    });

    test('never 0 for real keys, never negative, fits 32 bits', () {
      for (final k in ['a', 'doc1', 'x' * 100, '']) {
        final id = stableNotificationId(k);
        expect(id, greaterThanOrEqualTo(0));
        expect(id, lessThan(0x80000000));
      }
      expect(stableNotificationId('doc1'), isNot(0));
    });
  });

  group('when a local notification is shown', () {
    test('background message WITH a notification part: none (Android shows it)', () {
      expect(localNoticeFor(msg(title: 'T', body: 'B'), foreground: false), isNull);
    });

    test('foreground message with a notification part: shown', () {
      final n = localNoticeFor(msg(title: 'T', body: 'B'), foreground: true);
      expect(n, isNotNull);
      expect(n!.title, 'T');
      expect(n.body, 'B');
    });

    test('background data-only message: shown, from data', () {
      final n = localNoticeFor(
        msg(data: {'title': 'Data title', 'body': 'Data body', 'link': '/events'}),
        foreground: false,
      );
      expect(n, isNotNull);
      expect(n!.title, 'Data title');
      expect(n.body, 'Data body');
    });

    test('foreground data-only message: shown', () {
      expect(localNoticeFor(msg(data: {'title': 'x'}), foreground: true), isNotNull);
    });

    test('a data-only message with nothing to say is not shown', () {
      expect(localNoticeFor(msg(data: {'link': '/events'}), foreground: false), isNull);
      expect(localNoticeFor(msg(), foreground: true), isNull);
    });
  });

  group('ids and payload', () {
    test('two announcements get two ids; the same one replaces itself', () {
      final a1 = localNoticeFor(msg(title: 'A', body: 'x', data: {'notificationId': 'n1'}), foreground: true)!;
      final a2 = localNoticeFor(msg(title: 'A again', body: 'y', data: {'notificationId': 'n1'}), foreground: true)!;
      final b = localNoticeFor(msg(title: 'B', body: 'x', data: {'notificationId': 'n2'}), foreground: true)!;
      expect(a1.id, a2.id);
      expect(a1.id, isNot(b.id));
      expect(a1.id, isNot(0));
    });

    test('without notificationId the message id is used, then the text', () {
      final byMessage = localNoticeFor(msg(title: 'A', body: 'x', messageId: 'm1'), foreground: true)!;
      final other = localNoticeFor(msg(title: 'A', body: 'x', messageId: 'm2'), foreground: true)!;
      expect(byMessage.id, isNot(other.id));
      final noIds1 = localNoticeFor(msg(title: 'A', body: 'x'), foreground: true)!;
      final noIds2 = localNoticeFor(msg(title: 'B', body: 'x'), foreground: true)!;
      expect(noIds1.id, isNot(noIds2.id));
    });

    test('the payload carries the data back for the tap', () {
      final n = localNoticeFor(
        msg(title: 'T', body: 'B', data: {'notificationId': 'n1', 'link': 'https://x.org/events/a'}),
        foreground: true,
      )!;
      expect(jsonDecode(n.payload), {'notificationId': 'n1', 'link': 'https://x.org/events/a'});
      expect(decodePayload(n.payload)['link'], 'https://x.org/events/a');
    });

    test('decodePayload copes with nothing and with junk', () {
      expect(decodePayload(null), isEmpty);
      expect(decodePayload(''), isEmpty);
      expect(decodePayload('not json'), isEmpty);
      expect(decodePayload('[1,2]'), isEmpty);
    });
  });
}
