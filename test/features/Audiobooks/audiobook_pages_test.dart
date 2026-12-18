import 'package:arjun_guruji/features/Audiobooks/presentation/pages/audiobook_page.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/pages/audiobooks_page.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/pages/listen_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ui_fakes.dart';

void main() {
  late UiRig rig;

  setUp(() => rig = UiRig());
  tearDown(() => rig.dispose());

  Future<void> open(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(rig.app(page));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  group('shelf', () {
    testWidgets(
        'lists the book with chapters and length and offers Start listening',
        (tester) async {
      await open(
          tester, AudiobooksPage(catalog: rig.catalog, store: rig.store));
      expect(find.text('ಗುರುದಾರಿ'), findsOneWidget);
      expect(find.text('3 chapters · 5 min'), findsOneWidget);
      expect(find.text('Start listening'), findsOneWidget);
    });

    testWidgets(
        'shows the whole-book progress and Continue with chapter and time',
        (tester) async {
      rig.store.save('gurudaari', 1, 40);
      await open(
          tester, AudiobooksPage(catalog: rig.catalog, store: rig.store));
      expect(find.text('Continue · Chapter 1 at 0:40'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
    });

    testWidgets('tapping the book opens its page', (tester) async {
      await open(
          tester, AudiobooksPage(catalog: rig.catalog, store: rig.store));
      await tester.tap(find.text('ಗುರುದಾರಿ'));
      await tester.pumpAndSettle();
      expect(find.text('CHAPTERS'), findsOneWidget);
    });
  });

  group('book page', () {
    testWidgets('lists every chapter with its length', (tester) async {
      await open(
          tester,
          AudiobookPage(
              bookId: 'gurudaari', catalog: rig.catalog, store: rig.store));
      for (var n = 0; n < 3; n++) {
        expect(find.text('Title $n'), findsWidgets);
      }
      expect(find.text('1:40'), findsNWidgets(3));
      expect(find.text('Start listening'), findsOneWidget);
    });

    testWidgets(
        'chapters heard to 97% say Heard, part-heard ones say time left, and Continue points at the next',
        (tester) async {
      rig.store.save('gurudaari', 0, 97);
      await open(
          tester,
          AudiobookPage(
              bookId: 'gurudaari', catalog: rig.catalog, store: rig.store));
      expect(find.text('Heard'), findsOneWidget);
      expect(find.text('Continue listening'), findsOneWidget);
      expect(find.textContaining('Chapter 1 · 1:40 left'), findsOneWidget);

      rig.store.save('gurudaari', 1, 30);
      await tester.pump();
      expect(find.text('1:10 left'), findsOneWidget);
      expect(find.text('Chapter 1 · 1:10 left'), findsOneWidget);
    });

    testWidgets('an unknown book says so', (tester) async {
      await open(
          tester,
          AudiobookPage(
              bookId: 'nope', catalog: rig.catalog, store: rig.store));
      expect(find.text('Audiobook not found'), findsOneWidget);
    });

    testWidgets('tapping a chapter opens the read-along screen',
        (tester) async {
      await open(
          tester,
          AudiobookPage(
              bookId: 'gurudaari', catalog: rig.catalog, store: rig.store));
      await tester.tap(find.text('Title 1'));
      await tester.pumpAndSettle();
      expect(find.byType(ListenPage), findsOneWidget);
      expect(find.text('Chapter 1'), findsWidgets);
    });
  });
}
