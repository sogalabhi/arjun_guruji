import 'dart:async';

import 'package:arjun_guruji/features/Search/domain/search_source.dart';
import 'package:arjun_guruji/features/Search/presentation/pages/search_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const hint = 'Search books, astottara, audio and lyrics';
const nothing = 'Nothing found. Try a different word or spelling.';

SearchEntry entry(String title, String section,
        {void Function(BuildContext)? open, IconData icon = Icons.menu_book_rounded}) =>
    SearchEntry(
      key: '$section/$title',
      title: title,
      section: section,
      icon: icon,
      open: open ?? (_) {},
    );

SearchSource source(String id, List<SearchEntry> entries, {String? label}) =>
    SearchSource(id: id, label: label ?? id, load: () async => entries);

SearchSource failing(String id) => SearchSource(
      id: id,
      label: id,
      load: () async => throw Exception('offline'),
    );

Future<void> pumpSearch(
  WidgetTester tester,
  List<SearchSource> sources, {
  String initialQuery = '',
}) async {
  tester.view.physicalSize = const Size(412, 892);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: SearchPage(initialQuery: initialQuery, sources: () => sources),
  ));
  await tester.pump();
  await tester.pump();
}

Future<void> type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump();
}

void main() {
  final books = source('books', [
    entry('ಲಘು ಗುರುಚರಿತ್ರೆ', 'Book'),
    entry('ಸಾಯಿ ಚರಿತ್ರೆ', 'Book'),
  ]);
  final astottara = source('astottara', [
    entry('3. ಶ್ರೀಧರ ಅಷ್ಟೋತ್ತರ', 'Astottara', icon: Icons.auto_stories_rounded),
    entry('6. ಸಾಯಿಬಾಬಾ ಅಷ್ಟೋತ್ತರ', 'Astottara', icon: Icons.auto_stories_rounded),
  ]);
  final audio = source('audio', [
    entry('Sai Baba Arati', 'Audio · Arati', icon: Icons.music_note_rounded),
  ]);
  final lyrics = source('lyrics', [
    entry('ಹೇ ಸಾಯಿರಾಮ್', 'Lyrics · ಇತರೆ', icon: Icons.lyrics_rounded),
  ]);

  group('empty and no results', () {
    testWidgets('an empty box shows a short hint, not results', (tester) async {
      await pumpSearch(tester, [books, astottara, audio, lyrics]);
      expect(find.text(hint), findsOneWidget);
      expect(find.text('Book'), findsNothing);
      expect(find.text('Search books, audio, lyrics…'), findsOneWidget); // box hint
    });

    testWidgets('a blank query counts as empty', (tester) async {
      await pumpSearch(tester, [books]);
      await type(tester, '   ');
      expect(find.text(hint), findsOneWidget);
    });

    testWidgets('no match says so', (tester) async {
      await pumpSearch(tester, [books, astottara, audio, lyrics]);
      await type(tester, 'xyzzy');
      expect(find.text(nothing), findsOneWidget);
      expect(find.text('Book'), findsNothing);
    });

    testWidgets('a link query fills the box and searches', (tester) async {
      await pumpSearch(tester, [books, astottara], initialQuery: 'sreedhara');
      expect(find.text('sreedhara'), findsOneWidget);
      expect(find.text('3. ಶ್ರೀಧರ ಅಷ್ಟೋತ್ತರ'), findsOneWidget);
    });

    testWidgets('Clear empties the box and brings the hint back', (tester) async {
      await pumpSearch(tester, [books]);
      await type(tester, 'sai');
      expect(find.text('ಸಾಯಿ ಚರಿತ್ರೆ'), findsOneWidget);
      await tester.tap(find.byTooltip('Clear'));
      await tester.pump();
      expect(find.text(hint), findsOneWidget);
      expect(find.byTooltip('Clear'), findsNothing);
    });
  });

  group('results', () {
    testWidgets('English letters find Kannada titles from every source, with sections',
        (tester) async {
      await pumpSearch(tester, [books, astottara, audio, lyrics]);
      await type(tester, 'sai');
      expect(find.text('ಸಾಯಿ ಚರಿತ್ರೆ'), findsOneWidget);
      expect(find.text('6. ಸಾಯಿಬಾಬಾ ಅಷ್ಟೋತ್ತರ'), findsOneWidget);
      expect(find.text('Sai Baba Arati'), findsOneWidget);
      expect(find.text('ಹೇ ಸಾಯಿರಾಮ್'), findsOneWidget);
      expect(find.text('Book'), findsOneWidget);
      expect(find.text('Astottara'), findsOneWidget);
      expect(find.text('Audio · Arati'), findsOneWidget);
      expect(find.text('Lyrics · ಇತರೆ'), findsOneWidget);
      expect(find.text('4 results'), findsOneWidget);
      // Not a match:
      expect(find.text('ಲಘು ಗುರುಚರಿತ್ರೆ'), findsNothing);
    });

    testWidgets('different spellings find the same item', (tester) async {
      for (final q in ['sreedhara', 'shridhar', 'ಶ್ರೀಧರ']) {
        await pumpSearch(tester, [astottara]);
        await type(tester, q);
        expect(find.text('3. ಶ್ರೀಧರ ಅಷ್ಟೋತ್ತರ'), findsOneWidget, reason: q);
        expect(find.text('1 result'), findsOneWidget, reason: q);
      }
    });

    testWidgets('best matches come first, not source by source', (tester) async {
      // The audio title starts with "sai" (100) and the book has it as a whole
      // word (4); the astottara only starts a word with it (3). Source order
      // (books, astottara, audio, lyrics) would have put the audio last.
      await pumpSearch(tester, [books, astottara, audio, lyrics]);
      await type(tester, 'sai');
      double top(String t) => tester.getTopLeft(find.text(t)).dy;
      expect(top('Sai Baba Arati'), lessThan(top('6. ಸಾಯಿಬಾಬಾ ಅಷ್ಟೋತ್ತರ')));
      expect(top('ಸಾಯಿ ಚರಿತ್ರೆ'), lessThan(top('6. ಸಾಯಿಬಾಬಾ ಅಷ್ಟೋತ್ತರ')));
    });

    testWidgets('a result row is at least 48 dp tall', (tester) async {
      await pumpSearch(tester, [books]);
      await type(tester, 'sai');
      final row = find.ancestor(of: find.text('Book'), matching: find.byType(InkWell));
      expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
    });

    testWidgets('tapping a result opens that item', (tester) async {
      final opened = <String>[];
      final src = source('books', [
        entry('ಸಾಯಿ ಚರಿತ್ರೆ', 'Book', open: (_) => opened.add('book')),
        entry('Sai Arati', 'Audio · Arati', open: (_) => opened.add('audio')),
      ]);
      await pumpSearch(tester, [src]);
      await type(tester, 'sai');
      await tester.tap(find.text('Sai Arati'));
      await tester.pump();
      expect(opened, ['audio']);
      await tester.tap(find.text('ಸಾಯಿ ಚರಿತ್ರೆ'));
      await tester.pump();
      expect(opened, ['audio', 'book']);
    });
  });

  group('loading and errors', () {
    testWidgets('shows a loading state until a source answers', (tester) async {
      final gate = Completer<List<SearchEntry>>();
      final slow = SearchSource(id: 'slow', label: 'slow', load: () => gate.future);
      await pumpSearch(tester, [slow]);
      await type(tester, 'sai');
      expect(find.text('Searching…'), findsOneWidget);
      gate.complete([entry('Sai Arati', 'Audio · Arati')]);
      await tester.pump();
      await tester.pump();
      expect(find.text('Searching…'), findsNothing);
      expect(find.text('Sai Arati'), findsOneWidget);
    });

    testWidgets('results from a loaded source show while another still loads',
        (tester) async {
      final gate = Completer<List<SearchEntry>>();
      final slow = SearchSource(id: 'slow', label: 'slow', load: () => gate.future);
      await pumpSearch(tester, [books, slow]);
      await type(tester, 'sai');
      expect(find.text('ಸಾಯಿ ಚರಿತ್ರೆ'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      gate.complete([]);
      await tester.pump();
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('when everything fails: a friendly message and Try again',
        (tester) async {
      var fail = true;
      final flaky = SearchSource(
        id: 'flaky',
        label: 'flaky',
        load: () async {
          if (fail) throw Exception('offline');
          return [entry('Sai Arati', 'Audio · Arati')];
        },
      );
      await pumpSearch(tester, [flaky, failing('other')]);
      await type(tester, 'sai');
      expect(find.text('Could not load the search.'), findsOneWidget);
      expect(find.text('Check your internet and try again.'), findsOneWidget);
      expect(find.textContaining('Exception'), findsNothing);
      expect(find.text('Try again'), findsOneWidget);

      fail = false;
      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Could not load the search.'), findsNothing);
      expect(find.text('Sai Arati'), findsOneWidget);
      // The still-failing source is named next to the results.
      expect(find.text('Could not load other.'), findsOneWidget);
    });

    testWidgets('one failed source does not hide the others', (tester) async {
      await pumpSearch(tester, [books, failing('audio')]);
      await type(tester, 'sai');
      expect(find.text('ಸಾಯಿ ಚರಿತ್ರೆ'), findsOneWidget);
      expect(find.text('Could not load audio.'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('a failed source with no matches still says nothing found',
        (tester) async {
      await pumpSearch(tester, [books, failing('audio')]);
      await type(tester, 'xyzzy');
      expect(find.text(nothing), findsOneWidget);
      expect(find.text('Could not load audio.'), findsOneWidget);
    });

    testWidgets('works offline from what is on the phone', (tester) async {
      final offline = SearchSource(
        id: 'books',
        label: 'books',
        cached: () => [entry('ಸಾಯಿ ಚರಿತ್ರೆ', 'Book')],
        load: () async => throw Exception('offline'),
      );
      await pumpSearch(tester, [offline]);
      await type(tester, 'sai');
      expect(find.text('ಸಾಯಿ ಚರಿತ್ರೆ'), findsOneWidget);
      expect(find.text('Could not load books.'), findsNothing);
      expect(find.text('Could not load the search.'), findsNothing);
    });

    testWidgets('phone copies show at once and are replaced by fresh ones',
        (tester) async {
      final gate = Completer<List<SearchEntry>>();
      final src = SearchSource(
        id: 'books',
        label: 'books',
        cached: () => [entry('Old sai', 'Book')],
        load: () => gate.future,
      );
      await pumpSearch(tester, [src]);
      await type(tester, 'sai');
      expect(find.text('Old sai'), findsOneWidget);
      gate.complete([entry('New sai', 'Book')]);
      await tester.pump();
      await tester.pump();
      expect(find.text('Old sai'), findsNothing);
      expect(find.text('New sai'), findsOneWidget);
    });

    testWidgets('a source that opts out does not load when it has a phone copy',
        (tester) async {
      var loads = 0;
      final src = SearchSource(
        id: 'lyrics',
        label: 'lyrics',
        cached: () => [entry('Sai', 'Lyrics · x')],
        refreshWhenCached: false,
        load: () async {
          loads++;
          return [];
        },
      );
      await pumpSearch(tester, [src]);
      expect(loads, 0);
      await type(tester, 'sai');
      expect(find.text('Sai'), findsOneWidget);
    });
  });
}
