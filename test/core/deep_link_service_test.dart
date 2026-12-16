import 'dart:async';

import 'package:arjun_guruji/core/links/app_link_navigator.dart';
import 'package:arjun_guruji/core/links/deep_link_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingNavigator extends AppLinkNavigator {
  final List<Uri> received = [];
  _RecordingNavigator() : super(loadEvents: () async => const [], loadAudio: () async => const []);

  @override
  Future<void> handleIncomingLink(Uri uri) async => received.add(uri);
}

void main() {
  test('every incoming link goes to the navigator, and start() is safe to call twice', () async {
    final controller = StreamController<Uri>();
    var listens = 0;
    final nav = _RecordingNavigator();
    final service = DeepLinkService(nav, links: () {
      listens++;
      return controller.stream;
    });

    service
      ..start()
      ..start();
    controller
      ..add(Uri.parse('https://arjunguruji.vercel.app/events/datta-jayanti-2026'))
      ..add(Uri.parse('https://arjunguruji.vercel.app/notices'));
    await Future<void>.delayed(Duration.zero);

    expect(listens, 1);
    expect(nav.received.map((u) => u.path), ['/events/datta-jayanti-2026', '/notices']);
    await service.stop();
    await controller.close();
  });
}
