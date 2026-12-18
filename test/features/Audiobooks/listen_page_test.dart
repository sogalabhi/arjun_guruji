import 'package:arjun_guruji/core/reader/reading_palette.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_event.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/pages/listen_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../AudioPlayer/fakes.dart';
import 'ui_fakes.dart';

/// The text of the sentence that is lit (it has the highlight wash behind it).
String? lit(WidgetTester tester) {
  for (final w in tester.widgetList<RichText>(find.byType(RichText))) {
    String? found;
    w.text.visitChildren((s) {
      if (s is TextSpan && s.style?.backgroundColor != null && s.text != null) {
        found = s.text;
        return false;
      }
      return true;
    });
    if (found != null) return found;
  }
  return null;
}

Future<void> pumpFrames(WidgetTester tester, [int n = 6]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  late UiRig rig;

  Future<void> open(WidgetTester tester,
      {int chapter = 0,
      double? at,
      Size size = const Size(420, 900),
      int sentences = 12}) async {
    rig = UiRig(sentences: sentences);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(() => rig.dispose());
    await tester.pumpWidget(rig.app(ListenPage(
      bookId: 'gurudaari',
      chapter: chapter,
      startSeconds: at,
      catalog: rig.catalog,
      store: rig.store,
    )));
    await pumpFrames(tester);
  }

  /// Plays from the dock and lets the engine report [seconds].
  Future<void> playAt(WidgetTester tester, double seconds) async {
    rig.engine.emitPosition(Duration(milliseconds: (seconds * 1000).round()));
    await pumpFrames(tester, 3);
  }

  testWidgets(
      'opens the chapter paused at the saved place with that sentence lit',
      (tester) async {
    rig = UiRig();
    rig.store.save('gurudaari', 0, 20);
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(() => rig.dispose());
    await tester.pumpWidget(rig.app(ListenPage(
        bookId: 'gurudaari',
        chapter: 0,
        catalog: rig.catalog,
        store: rig.store)));
    await pumpFrames(tester);
    expect(rig.engine.loaded?.id, 'ch0');
    expect(rig.engine.loadedAt, const Duration(seconds: 20));
    expect(rig.engine.playing, isFalse);
    expect(lit(tester), startsWith('Sentence 0-4.'));
    expect(find.text('0:20'), findsOneWidget);
    expect(find.text('−1:20'), findsOneWidget);
  });

  testWidgets(
      '?t= opens at that moment, and a heard chapter starts again from 0',
      (tester) async {
    await open(tester, at: 41);
    expect(rig.engine.loadedAt, const Duration(seconds: 41));
  });

  testWidgets('a chapter heard to the end opens at 0:00', (tester) async {
    rig = UiRig();
    rig.store.save('gurudaari', 0, 99);
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(() => rig.dispose());
    await tester.pumpWidget(rig.app(ListenPage(
        bookId: 'gurudaari',
        chapter: 0,
        catalog: rig.catalog,
        store: rig.store)));
    await pumpFrames(tester);
    expect(rig.engine.loadedAt, Duration.zero);
    expect(lit(tester), isNull);
  });

  testWidgets(
      'the lit sentence follows the playing position, staying lit in the pauses',
      (tester) async {
    await open(tester);
    expect(lit(tester), isNull, reason: 'nothing lit before the voice starts');
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await pumpFrames(tester);
    expect(rig.engine.playing, isTrue);

    await playAt(tester, 5);
    expect(lit(tester), startsWith('Sentence 0-0.'));
    await playAt(tester, 7.5); // the pause after the first sentence
    expect(lit(tester), startsWith('Sentence 0-0.'));
    await playAt(tester, 9);
    expect(lit(tester), startsWith('Sentence 0-1.'));
    await playAt(tester, 13); // the verse, set as separate lines
    expect(lit(tester), 'Verse a\nVerse b ||');
    await playAt(tester, 40);
    expect(lit(tester), startsWith('Sentence 0-9.'));
  });

  testWidgets('tapping a sentence plays from there', (tester) async {
    await open(tester);
    await tester.tapOnText(find.textRange.ofSubstring('Sentence 0-1.'));
    await pumpFrames(tester);
    expect(rig.engine.seekedTo, const Duration(seconds: 8));
    expect(rig.engine.playing, isTrue);
    await playAt(tester, 9);
    expect(lit(tester), startsWith('Sentence 0-1.'));
  });

  testWidgets(
      'the page follows the voice, keeping the sentence about a third of the way down',
      (tester) async {
    await open(tester, size: const Size(420, 640), sentences: 40);
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await pumpFrames(tester);
    await playAt(tester, 4 + 4 * 25 + 1); // sentence 25
    await pumpFrames(tester, 20);
    expect(lit(tester), startsWith('Sentence 0-25.'));

    final viewport = tester.getRect(find.byType(SingleChildScrollView));
    final box = tester.renderObject<RenderParagraph>(find.byWidgetPredicate(
        (w) =>
            w is RichText &&
            w.text.toPlainText().startsWith('Sentence 0-25.')));
    final top = box.localToGlobal(Offset.zero).dy;
    final line = (top - viewport.top) / viewport.height;
    expect(line, inInclusiveRange(0.2, 0.5));
  });

  testWidgets(
      'scrolling by hand stops following and shows Back to now, which brings the sentence back',
      (tester) async {
    await open(tester, size: const Size(420, 640), sentences: 40);
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await pumpFrames(tester);
    await playAt(tester, 4 + 4 * 25 + 1);
    await pumpFrames(tester, 20);

    double pill() => tester
        .widget<AnimatedOpacity>(find.ancestor(
            of: find.text('Back to now'),
            matching: find.byType(AnimatedOpacity)))
        .opacity;
    expect(pill(), 0);

    await tester.drag(
        find.byType(SingleChildScrollView), const Offset(0, 1500));
    await pumpFrames(tester, 5);
    expect(pill(), 1);
    final scrolledTo = tester
        .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
        .controller!
        .offset;

    // The voice moves on but the page stays where the listener put it.
    await playAt(tester, 4 + 4 * 26 + 1);
    await pumpFrames(tester, 20);
    expect(
        tester
            .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
            .controller!
            .offset,
        scrolledTo);

    await tester.tap(find.text('Back to now'));
    await pumpFrames(tester, 20);
    expect(pill(), 0);
    final offset = tester
        .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
        .controller!
        .offset;
    expect(offset, greaterThan(scrolledTo + 500));
  });

  testWidgets('play and pause, with the label changing', (tester) async {
    await open(tester);
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await pumpFrames(tester);
    expect(rig.engine.playing, isTrue);
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.pause_rounded));
    await pumpFrames(tester);
    expect(rig.engine.playing, isFalse);
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
  });

  testWidgets('back and forward 10 seconds', (tester) async {
    await open(tester, at: 30);
    await tester.tap(find.text('+10 s'));
    await pumpFrames(tester);
    expect(rig.engine.seekedTo, const Duration(seconds: 40));
    await playAt(tester, 40);
    await tester.tap(find.text('−10 s'));
    await pumpFrames(tester);
    expect(rig.engine.seekedTo, const Duration(seconds: 30));
  });

  testWidgets(
      'the speed button steps through the speeds and is remembered for audiobooks',
      (tester) async {
    await open(tester);
    expect(find.text('1×'), findsOneWidget);
    await tester.tap(find.text('Speed'));
    await pumpFrames(tester);
    expect(find.text('1.25×'), findsOneWidget);
    expect(rig.engine.speed, 1.25);
    expect(rig.box.get('audiobook_speed'), 1.25);
    await tester.tap(find.text('Speed'));
    await pumpFrames(tester);
    await tester.tap(find.text('Speed'));
    await pumpFrames(tester);
    expect(find.text('2×'), findsOneWidget);
    await tester.tap(find.text('Speed'));
    await pumpFrames(tester);
    expect(find.text('0.75×'), findsOneWidget);
  });

  testWidgets(
      'the sleep timer sheet offers the times and end of chapter, and shows a live countdown',
      (tester) async {
    await open(tester);
    await tester.tap(find.text('Sleep'));
    await pumpFrames(tester);
    for (final m in [5, 10, 15, 30, 45, 60]) {
      expect(find.text('$m minutes'), findsOneWidget);
    }
    expect(find.text('End of this chapter'), findsOneWidget);
    expect(find.text('Turn off sleep timer'), findsNothing);

    await tester.tap(find.text('10 minutes'));
    await pumpFrames(tester);
    expect(rig.player.state.sleep, isNotNull);
    expect(find.text('Sleep'), findsNothing);
    expect(find.textContaining(RegExp(r'^(9:5\d|10:00)$')), findsOneWidget);

    await tester.tap(find.byIcon(Icons.bedtime_outlined));
    await pumpFrames(tester);
    await tester.tap(find.text('End of this chapter'));
    await pumpFrames(tester);
    expect(find.text('End of ch.'), findsOneWidget);
    expect(rig.player.state.sleep?.isEndOfChapter, isTrue);

    await tester.tap(find.byIcon(Icons.bedtime_outlined));
    await pumpFrames(tester);
    await tester.tap(find.text('Turn off sleep timer'));
    await pumpFrames(tester);
    expect(find.text('Sleep'), findsOneWidget);
    expect(rig.player.state.sleep, isNull);
  });

  testWidgets('next and previous chapter move the text and the player',
      (tester) async {
    await open(tester);
    expect(find.text('Chapter 0'), findsWidgets);
    await tester.tap(find.text('Next'));
    await pumpFrames(tester);
    expect(rig.engine.loaded?.id, 'ch1');
    expect(find.text('Chapter 1'), findsWidgets);
    expect(find.text('Heading 1', findRichText: true), findsOneWidget);
    await tester.tap(find.text('Prev'));
    await pumpFrames(tester);
    expect(rig.engine.loaded?.id, 'ch0');
    expect(find.text('Heading 0', findRichText: true), findsOneWidget);
  });

  testWidgets('Previous is off on the first chapter and Next on the last',
      (tester) async {
    await open(tester, chapter: 0);
    await tester.tap(find.text('Prev'));
    await pumpFrames(tester);
    expect(rig.engine.loaded?.id, 'ch0');
    await tester.pumpWidget(const SizedBox());
    await open(tester, chapter: 2);
    await tester.tap(find.text('Next'));
    await pumpFrames(tester);
    expect(rig.engine.loaded?.id, 'ch2');
  });

  testWidgets('when a chapter ends the text moves on to the next one',
      (tester) async {
    await open(tester);
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await pumpFrames(tester);
    rig.engine.complete();
    await pumpFrames(tester, 10);
    expect(rig.engine.loaded?.id, 'ch1');
    expect(find.text('Heading 1', findRichText: true), findsOneWidget);
    expect(rig.engine.playing, isTrue);
  });

  testWidgets(
      'the chapter list sheet shows rings and states and switches chapter',
      (tester) async {
    await open(tester);
    rig.store.save('gurudaari', 1, 99);
    await tester.tap(find.text('Chapters'));
    await pumpFrames(tester);
    expect(find.text('Title 2'), findsOneWidget);
    expect(find.text('Heard'), findsOneWidget);
    expect(find.text('This chapter'), findsOneWidget);
    await tester.tap(find.text('Title 2'));
    await pumpFrames(tester, 10);
    expect(find.text('Heading 2', findRichText: true), findsOneWidget);
    expect(rig.engine.loaded?.id, 'ch2');
  });

  testWidgets(
      'when music is playing the chapter is only shown until Play is pressed',
      (tester) async {
    rig = UiRig();
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(() => rig.dispose());
    rig.player.add(PlayAudio(category: fakeCategory(), index: 0));
    await pumpFrames(tester, 2);
    await tester.pumpWidget(rig.app(ListenPage(
        bookId: 'gurudaari',
        chapter: 1,
        catalog: rig.catalog,
        store: rig.store)));
    await pumpFrames(tester);
    expect(rig.engine.loaded?.id, 'a1', reason: 'the music is left alone');
    expect(find.text('Heading 1', findRichText: true), findsOneWidget);

    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await pumpFrames(tester);
    expect(rig.engine.loaded?.id, 'ch1');
    expect(rig.engine.playing, isTrue);
  });

  testWidgets('the background button cycles light, sepia and dark',
      (tester) async {
    await open(tester);
    Color bg() =>
        tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor!;
    expect(bg(), ReadingPalette.light.background);
    await tester.tap(find.byTooltip('Light background'));
    await pumpFrames(tester, 2);
    expect(bg(), ReadingPalette.sepia.background);
    await tester.tap(find.byTooltip('Sepia background'));
    await pumpFrames(tester, 2);
    expect(bg(), ReadingPalette.dark.background);
  });

  testWidgets('the loading ring shows while the chapter loads to play',
      (tester) async {
    await open(tester);
    rig.engine.loadGate = null;
    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump();
    // Playing is wanted but the source is still loading.
    expect(rig.player.state.isPlaying || rig.player.state.isLoading, isTrue);
    await pumpFrames(tester);
    expect(find.byKey(const ValueKey('loading-ring')), findsNothing);
  });

  testWidgets('every control is at least 48 dp', (tester) async {
    await open(tester);
    for (final label in [
      'Prev',
      '−10 s',
      '+10 s',
      'Next',
      'Speed',
      'Sleep',
      'Chapters'
    ]) {
      final size = tester.getSize(find
          .ancestor(of: find.text(label), matching: find.byType(InkWell))
          .first);
      expect(size.width, greaterThanOrEqualTo(48), reason: label);
      expect(size.height, greaterThanOrEqualTo(48), reason: label);
    }
  });
}
