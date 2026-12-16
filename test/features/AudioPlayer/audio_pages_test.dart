import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/entity/category.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_bloc.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_event.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/pages/audio_list_page.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/pages/audio_player_page.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/widgets/now_playing_snackbar.dart';
import 'package:arjun_guruji/features/Settings/data/datasource/settings_local_ds.dart';
import 'package:arjun_guruji/features/Settings/data/repository/settings_repository_impl.dart';
import 'package:arjun_guruji/features/Settings/domain/usecases/get_settings_usecase.dart';
import 'package:arjun_guruji/features/Settings/domain/usecases/save_settings_usecase.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_bloc.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_event.dart';

import 'fakes.dart';

CategoryEntity testCategory() => fakeCategory(audios: [
      fakeTrack(1, lyrics: 'Line one\nLine two'),
      fakeTrack(2, title: ''),
      fakeTrack(3),
      fakeTrack(4),
    ]);

late FakeAudioEngine engine;
late GlobalAudioPlayerBloc bloc;

/// Lets the bloc's events and the page animations run, without waiting for
/// endless animations (the equaliser) to finish.
Future<void> settleUi(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void setPhone(WidgetTester tester, {Size size = const Size(412, 892)}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> pumpApp(WidgetTester tester, Widget home,
    {SettingsBloc? settings}) async {
  setPhone(tester);
  engine = FakeAudioEngine();
  bloc = makeBloc(engine, MemoryBox());
  addTearDown(bloc.close);
  Widget app = BlocProvider.value(value: bloc, child: MaterialApp(home: home));
  if (settings != null) app = BlocProvider.value(value: settings, child: app);
  await tester.pumpWidget(app);
  await settleUi(tester);
}

void main() {
  group('category page', () {
    testWidgets(
        'shows the count, Play all, Shuffle, numbers, Lyrics tag and Untitled track',
        (tester) async {
      await pumpApp(tester, AudioListPage(category: testCategory()));

      expect(find.text('4 tracks'), findsOneWidget);
      expect(find.text('Play all'), findsOneWidget);
      expect(find.text('Shuffle'), findsOneWidget);
      for (final n in ['1', '2', '3', '4']) {
        expect(find.text(n), findsOneWidget);
      }
      expect(find.text('Track 1'), findsOneWidget);
      expect(find.text('Untitled track'), findsOneWidget);
      // Only the track with lyrics has the tag.
      expect(find.text('Lyrics'), findsOneWidget);
      expect(find.text('Now playing'), findsNothing);
    });

    testWidgets('a single track reads "1 track"', (tester) async {
      await pumpApp(tester,
          AudioListPage(category: fakeCategory(audios: [fakeTrack(1)])));
      expect(find.text('1 track'), findsOneWidget);
    });

    testWidgets(
        'Play all turns Shuffle off, plays the first track and opens the player',
        (tester) async {
      await pumpApp(tester, AudioListPage(category: testCategory()));
      bloc.add(const SetShuffleMode(true));
      await settleUi(tester);

      await tester.tap(find.text('Play all'));
      await settleUi(tester);

      expect(bloc.state.isShuffleEnabled, isFalse);
      expect(bloc.state.currentIndex, 0);
      expect(engine.loaded?.id, 'a1');
      expect(engine.playing, isTrue);
      expect(find.byType(AudioPlayerPage), findsOneWidget);
    });

    testWidgets('Shuffle turns Shuffle on and plays a track', (tester) async {
      await pumpApp(tester, AudioListPage(category: testCategory()));

      await tester.tap(find.text('Shuffle'));
      await settleUi(tester);

      expect(bloc.state.isShuffleEnabled, isTrue);
      expect(engine.loaded, isNotNull);
      expect(engine.playing, isTrue);
      expect(find.byType(AudioPlayerPage), findsOneWidget);
    });

    testWidgets('the current row says Now playing, then Paused',
        (tester) async {
      final category = testCategory();
      await pumpApp(tester, AudioListPage(category: category));
      bloc.add(PlayAudio(category: category, index: 2));
      await settleUi(tester);
      expect(find.text('Now playing'), findsOneWidget);

      bloc.add(PauseAudio());
      await settleUi(tester);
      expect(find.text('Now playing'), findsNothing);
      expect(find.text('Paused'), findsOneWidget);
    });

    testWidgets('tapping a track plays it and opens the player',
        (tester) async {
      await pumpApp(tester, AudioListPage(category: testCategory()));
      await tester.tap(find.text('Track 3'));
      await settleUi(tester);
      expect(engine.loaded?.id, 'a3');
      expect(find.byType(AudioPlayerPage), findsOneWidget);
    });

    testWidgets('an empty category says so and has no Play all',
        (tester) async {
      await pumpApp(tester, AudioListPage(category: fakeCategory(audios: [])));
      expect(find.text('0 tracks'), findsOneWidget);
      expect(find.text('Play all'), findsNothing);
      expect(find.textContaining('No tracks yet'), findsOneWidget);
    });
  });

  group('player', () {
    Future<void> openPlayer(WidgetTester tester,
        {int index = 0, SettingsBloc? settings}) async {
      final category = testCategory();
      await pumpApp(tester, AudioPlayerPage(category: category, index: index),
          settings: settings);
      bloc.add(PlayAudio(category: category, index: index));
      await settleUi(tester);
    }

    testWidgets('shows the track on the Image view with the three-way switch',
        (tester) async {
      await openPlayer(tester);
      for (final label in ['Image', 'Lyrics', 'Up next']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('Track 1'), findsOneWidget);
      expect(find.text('Arati'), findsOneWidget);
    });

    testWidgets('Lyrics shows the lyrics, or "No lyrics for this track"',
        (tester) async {
      await openPlayer(tester);
      await tester.tap(find.text('Lyrics'));
      await settleUi(tester);
      expect(find.textContaining('Line one'), findsOneWidget);
      expect(find.text('No lyrics for this track'), findsNothing);

      bloc.add(PlayNextAudio()); // track 2 has no lyrics
      await settleUi(tester);
      expect(find.text('No lyrics for this track'), findsOneWidget);
    });

    testWidgets('Lyrics use the reader text size from settings',
        (tester) async {
      final repo =
          SettingsRepositoryImpl(SettingsLocalDataSourceImpl(MemoryBox()));
      final settings = SettingsBloc(
        getSettingsUseCase: GetSettingsUseCase(repo),
        saveSettingsUseCase: SaveSettingsUseCase(repo),
      );
      addTearDown(settings.close);
      await openPlayer(tester, settings: settings);
      await tester.tap(find.text('Lyrics'));
      await settleUi(tester);
      Text lyrics() => tester.widget<Text>(find.textContaining('Line one'));
      expect(lyrics().style?.fontSize, 20); // the reader's default

      settings.add(const UpdateFontSize(28));
      await settleUi(tester);
      expect(lyrics().style?.fontSize, 28);
    });

    testWidgets('the switch pill slides to the chosen view', (tester) async {
      await openPlayer(tester);
      final pill = find.byKey(const ValueKey('view-pill'));
      final start = tester.getCenter(pill).dx;
      await tester.tap(find.text('Up next'));
      await settleUi(tester);
      expect(tester.getCenter(pill).dx, greaterThan(start + 100));
      await tester.tap(find.text('Image'));
      await settleUi(tester);
      expect(tester.getCenter(pill).dx, closeTo(start, 1));
    });

    testWidgets(
        'Up next lists the queue, highlights the current track and plays a tapped one',
        (tester) async {
      await openPlayer(tester, index: 1);
      await tester.tap(find.text('Up next'));
      await settleUi(tester);

      expect(find.text('Track 1'), findsOneWidget);
      expect(find.text('Untitled track'), findsWidgets);
      expect(find.text('Track 3'), findsOneWidget);
      expect(find.text('Track 4'), findsOneWidget);
      // The current track (2, untitled) carries the state in words.
      expect(find.text('Now playing'), findsOneWidget);

      await tester.tap(find.text('Track 4'));
      await settleUi(tester);
      expect(engine.loaded?.id, 'a4');
      expect(bloc.state.currentIndex, 3);
    });

    testWidgets(
        'every control has a text label, and Shuffle / Repeat state is in words',
        (tester) async {
      await openPlayer(tester);
      for (final label in [
        'Back 10 s',
        'Previous',
        'Pause',
        'Next',
        'Forward 10 s',
        'Shuffle: Off',
        'Repeat: Off'
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }

      await tester.tap(find.text('Shuffle: Off'));
      await settleUi(tester);
      expect(find.text('Shuffle: On'), findsOneWidget);

      await tester.tap(find.text('Repeat: Off'));
      await settleUi(tester);
      expect(find.text('Repeat: All'), findsOneWidget);
      await tester.tap(find.text('Repeat: All'));
      await settleUi(tester);
      expect(find.text('Repeat: One'), findsOneWidget);
      await tester.tap(find.text('Repeat: One'));
      await settleUi(tester);
      expect(find.text('Repeat: Off'), findsOneWidget);
    });

    testWidgets('Play / Pause toggles and the label follows', (tester) async {
      await openPlayer(tester);
      await tester.tap(find.text('Pause'));
      await settleUi(tester);
      expect(find.text('Play'), findsOneWidget);
      expect(engine.playing, isFalse);
      await tester.tap(find.text('Play'));
      await settleUi(tester);
      expect(find.text('Pause'), findsOneWidget);
      expect(engine.playing, isTrue);
    });

    testWidgets('Back 10 s and Forward 10 s seek', (tester) async {
      await openPlayer(tester);
      engine.emitDuration(const Duration(seconds: 100));
      engine.emitPosition(const Duration(seconds: 50));
      await settleUi(tester);
      expect(find.text('0:50'), findsOneWidget);
      expect(find.text('1:40'), findsOneWidget);

      await tester.tap(find.text('Forward 10 s'));
      await settleUi(tester);
      expect(engine.seekedTo, const Duration(seconds: 60));
      await tester.tap(find.text('Back 10 s'));
      await settleUi(tester);
      expect(engine.seekedTo, const Duration(seconds: 50));
    });

    testWidgets('while loading, Play / Pause stays tappable', (tester) async {
      final category = testCategory();
      await pumpApp(tester, AudioPlayerPage(category: category, index: 0));
      engine.loadGate = Completer<void>();
      bloc.add(PlayAudio(category: category, index: 0));
      await settleUi(tester);
      expect(bloc.state.isLoading, isTrue);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.tap(find.text('Pause'));
      await settleUi(tester);
      expect(find.text('Play'), findsOneWidget);
      engine.finishLoad();
      await settleUi(tester);
      expect(engine.playing, isFalse);
    });

    testWidgets(
        'an error shows the message and a large Try again that resumes at the same position',
        (tester) async {
      await openPlayer(tester);
      engine.emitDuration(const Duration(seconds: 200));
      engine.emitPosition(const Duration(seconds: 73));
      await settleUi(tester);
      engine.fail();
      await settleUi(tester);

      expect(
          find.text(
              "Couldn't play this track. Check your internet and try again."),
          findsOneWidget);
      final retry = find.widgetWithText(FilledButton, 'Try again');
      expect(retry, findsOneWidget);
      expect(tester.getSize(retry).height, greaterThanOrEqualTo(56));

      await tester.tap(retry);
      await settleUi(tester);
      expect(engine.loadedAt, const Duration(seconds: 73));
      expect(
          find.text(
              "Couldn't play this track. Check your internet and try again."),
          findsNothing);
      expect(engine.playing, isTrue);
    });

    testWidgets('a short phone screen scrolls instead of overflowing',
        (tester) async {
      final category = testCategory();
      await pumpApp(
        tester,
        AudioPlayerPage(category: category, index: 0),
      );
      // The test font is about twice as wide as the real one, so this is a strict check.
      tester.view.physicalSize = const Size(360, 560);
      bloc.add(PlayAudio(category: category, index: 0));
      await settleUi(tester);
      engine.fail();
      await settleUi(tester);
      final overflow = tester.takeException();
      if (overflow != null) fail((overflow as FlutterError).toStringDeep());
      // Everything is still reachable by scrolling.
      await tester.scrollUntilVisible(find.text('Repeat: Off'), 100);
      expect(find.text('Repeat: Off'), findsOneWidget);
    });

    testWidgets('leaving the player asks nothing and keeps playing',
        (tester) async {
      final category = testCategory();
      await pumpApp(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) =>
                        AudioPlayerPage(category: category, index: 0)),
              ),
              child: const Text('Open player'),
            ),
          ),
        ),
      );
      bloc.add(PlayAudio(category: category, index: 0));
      await tester.tap(find.text('Open player'));
      await settleUi(tester);
      expect(find.byType(AudioPlayerPage), findsOneWidget);
      expect(bloc.state.isPlayerPageOpen, isTrue);

      await tester.pageBack();
      await settleUi(tester);

      expect(find.byType(AudioPlayerPage), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Keep Playing'), findsNothing);
      expect(find.text('Stop & Leave'), findsNothing);
      expect(engine.playing, isTrue);
      expect(engine.log, isNot(contains('stop')));
      expect(bloc.state.isPlayerPageOpen, isFalse);
      expect(bloc.state.currentCategory, isNotNull);
    });
  });

  group('mini player', () {
    Future<void> pumpMini(WidgetTester tester) async {
      await pumpApp(
        tester,
        const Scaffold(
            body: Stack(
                children: [SizedBox.expand(), GlobalNowPlayingOverlay()])),
      );
      bloc.add(PlayAudio(category: testCategory(), index: 0));
      await settleUi(tester);
    }

    testWidgets(
        'shows the track with Play/Pause and Close labels and a progress line',
        (tester) async {
      await pumpMini(tester);
      expect(find.text('Track 1'), findsOneWidget);
      expect(find.text('Pause'), findsOneWidget);
      expect(find.text('Close'), findsOneWidget);
      expect(find.textContaining('Playing'), findsOneWidget);

      engine.emitDuration(const Duration(seconds: 100));
      engine.emitPosition(const Duration(seconds: 25));
      await settleUi(tester);
      final line = tester.widget<FractionallySizedBox>(find.descendant(
          of: find.byType(GlobalNowPlayingOverlay),
          matching: find.byType(FractionallySizedBox)));
      expect(line.widthFactor, closeTo(0.25, 0.001));
    });

    testWidgets('both buttons are at least 48 dp tall', (tester) async {
      await pumpMini(tester);
      for (final label in ['Pause', 'Close']) {
        final button =
            find.ancestor(of: find.text(label), matching: find.byType(InkWell));
        expect(tester.getSize(button.first).height, greaterThanOrEqualTo(48));
      }
    });

    testWidgets(
        'stays after the last track ends with Repeat off, paused at 0:00',
        (tester) async {
      await pumpMini(tester);
      bloc.add(PlayAudio(category: testCategory(), index: 3));
      await settleUi(tester);
      engine.emitPosition(const Duration(seconds: 30));
      engine.complete();
      await settleUi(tester);

      expect(find.text('Play'), findsOneWidget);
      expect(find.textContaining('Paused'), findsOneWidget);
      expect(bloc.state.currentCategory, isNotNull);
      expect(bloc.state.currentPosition, Duration.zero);
    });

    testWidgets('Close stops playback', (tester) async {
      await pumpMini(tester);
      await tester.tap(find.text('Close'));
      await settleUi(tester);
      expect(bloc.state.currentCategory, isNull);
      expect(engine.log, contains('stop'));
    });
  });
}
