import 'package:arjun_guruji/core/links/app_link_navigator.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/pages/audiobook_page.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/pages/audiobooks_page.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/pages/listen_page.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ui_fakes.dart';

void main() {
  late UiRig rig;
  final key = GlobalKey<NavigatorState>();

  Future<AppLinkNavigator> start(WidgetTester tester) async {
    rig = UiRig();
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(() => rig.dispose());
    await tester.pumpWidget(MultiBlocProvider(
      providers: [
        BlocProvider.value(value: rig.player),
        BlocProvider.value(value: rig.settings),
      ],
      child: MaterialApp(
          navigatorKey: key, home: const Scaffold(body: Text('Home'))),
    ));
    return AppLinkNavigator(
        navigatorKey: key, audiobooks: rig.catalog, audiobookStore: rig.store)
      ..markReady();
  }

  Future<void> pumpFor(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('/audiobooks opens the shelf', (tester) async {
    final nav = await start(tester);
    await nav.openLink('https://arjunguruji.vercel.app/audiobooks');
    await pumpFor(tester);
    expect(find.byType(AudiobooksPage), findsOneWidget);
  });

  testWidgets('/audiobooks/gurudaari opens the book page', (tester) async {
    final nav = await start(tester);
    await nav.handleIncomingLink(
        Uri.parse('https://arjunguruji.vercel.app/audiobooks/gurudaari'));
    await pumpFor(tester);
    expect(find.byType(AudiobookPage), findsOneWidget);
    expect(find.text('Title 2'), findsWidgets);
  });

  testWidgets('/audiobooks/gurudaari/1?t=42 opens the chapter at that time',
      (tester) async {
    final nav = await start(tester);
    await nav.openLink('/audiobooks/gurudaari/1?t=42');
    await pumpFor(tester);
    expect(find.byType(ListenPage), findsOneWidget);
    expect(rig.engine.loaded?.id, 'ch1');
    expect(rig.engine.loadedAt, const Duration(seconds: 42));
  });

  testWidgets('an unknown chapter opens the book, an unknown book the shelf',
      (tester) async {
    final nav = await start(tester);
    await nav.openLink('/audiobooks/gurudaari/99');
    await pumpFor(tester);
    expect(find.byType(AudiobookPage), findsOneWidget);
    expect(find.byType(ListenPage), findsNothing);
    key.currentState!.popUntil((r) => r.isFirst);
    await pumpFor(tester);
    await nav.openLink('/audiobooks/nobook');
    await pumpFor(tester);
    expect(find.byType(AudiobooksPage), findsOneWidget);
  });

  testWidgets('the read-along screen hides the mini player while it is open',
      (tester) async {
    final nav = await start(tester);
    await nav.openLink('/audiobooks/gurudaari/0');
    await pumpFor(tester);
    expect(rig.player.state.isPlayerPageOpen, isTrue);
    key.currentState!.pop();
    await pumpFor(tester);
    expect(rig.player.state.isPlayerPageOpen, isFalse);
    expect(rig.player.state, isA<GlobalAudioPlayerState>());
  });
}
