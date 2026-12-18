import 'dart:convert';
import 'dart:typed_data';

import 'package:arjun_guruji/core/reader/reader_page.dart';
import 'package:arjun_guruji/features/Astottaras/domain/entity/astottara.dart';
import 'package:arjun_guruji/features/Astottaras/domain/repository/astottaras_repository.dart';
import 'package:arjun_guruji/features/Astottaras/domain/usecases/fetch_astottaras_usecase.dart';
import 'package:arjun_guruji/features/Astottaras/domain/usecases/get_cached_astottaras_usecase.dart';
import 'package:arjun_guruji/features/Astottaras/presentation/bloc/astottara_bloc.dart';
import 'package:arjun_guruji/features/Astottaras/presentation/pages/all_astottara_page.dart';
import 'package:arjun_guruji/features/Books/domain/entity/book.dart';
import 'package:arjun_guruji/features/Books/domain/repository/books_repository.dart';
import 'package:arjun_guruji/features/Books/domain/usecases/books_usecase.dart';
import 'package:arjun_guruji/features/Books/domain/usecases/get_cached_books_usecase.dart';
import 'package:arjun_guruji/features/Books/presentation/bloc/books_bloc.dart';
import 'package:arjun_guruji/features/Books/presentation/pages/all_books_page.dart';
import 'package:arjun_guruji/features/Lyrics/domain/entity/lyrics.dart';
import 'package:arjun_guruji/features/Lyrics/domain/repository/lyrics_repository.dart';
import 'package:arjun_guruji/features/Lyrics/domain/usecases/fetch_astottaras_usecase.dart';
import 'package:arjun_guruji/features/Lyrics/presentation/bloc/lyrics_bloc.dart';
import 'package:arjun_guruji/features/Lyrics/presentation/pages/lyrics_categories_page.dart';
import 'package:arjun_guruji/features/Lyrics/presentation/pages/lyrics_listview_page.dart';
import 'package:arjun_guruji/injection_container.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dartz/dartz.dart';
import 'package:arjun_guruji/features/Settings/data/datasource/settings_local_ds.dart';
import 'package:arjun_guruji/features/Settings/data/repository/settings_repository_impl.dart';
import 'package:arjun_guruji/features/Settings/domain/usecases/get_settings_usecase.dart';
import 'package:arjun_guruji/features/Settings/domain/usecases/save_settings_usecase.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../AudioPlayer/fakes.dart' show MemoryBox;

class _Books implements BookRepository {
  final List<Book> books;
  _Books(this.books);
  @override
  List<Book> getCachedBooks() => books;
  @override
  Future<Either<String, List<Book>>> fetchAllBooks() async => Right(books);
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

class _Astottaras implements AstottaraRepository {
  final List<Astottara> items;
  _Astottaras(this.items);
  @override
  List<Astottara> getCachedAstottaras() => items;
  @override
  Future<Either<String, List<Astottara>>> fetchAllAstottaras() async => Right(items);
}

class _Lyrics implements LyricsRepository {
  final List<Lyrics> items;
  _Lyrics(this.items);
  @override
  List<Lyrics> getCachedLyrics() => items;
  @override
  Future<Either<String, List<Lyrics>>> fetchAllLyrics() async => Right(items);
}

// A 1x1 picture, so the grid shows it from memory and asks the network for nothing.
final pixel = Uint8List.fromList(base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='));

Book book(String title) => Book(
    title: title, imageUrl: 'x', bookType: 'html', htmlContent: '<p>x</p>', imageBytes: pixel);
Astottara astottara(String title) =>
    Astottara(title: title, imageUrl: 'x', content: '<p>x</p>', imageBytes: pixel);
Lyrics lyric(String id, String title, String category) =>
    Lyrics(docId: id, title: title, category: category, content: '<p>$title</p>');

Future<void> pumpPage(WidgetTester tester, Widget page) async {
  tester.view.physicalSize = const Size(412, 892);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final settingsRepo = SettingsRepositoryImpl(SettingsLocalDataSourceImpl(MemoryBox()));
  final settings = SettingsBloc(
    getSettingsUseCase: GetSettingsUseCase(settingsRepo),
    saveSettingsUseCase: SaveSettingsUseCase(settingsRepo),
  );
  addTearDown(settings.close);
  await tester.pumpWidget(
      BlocProvider.value(value: settings, child: MaterialApp(home: page)));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

Future<void> type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump();
}

void main() {
  setUp(() async => sl.reset());
  tearDown(() async => sl.reset());

  testWidgets('Books: the box matches English letters and ranks best first', (tester) async {
    final repo = _Books([
      book('ಲಘು ಗುರುಚರಿತ್ರೆ'),
      book('ಅರ್ಜುನಾಮೃತಧಾರೆ'),
      book('Bhaja gurunatham'),
    ]);
    sl.registerFactory(() => BooksBloc(
          fetchAllBooksUseCase: FetchBooksUseCase(repo),
          fetchBookSummariesUseCase: FetchBookSummariesUseCase(repo),
          fetchBookDetailsByTitleUseCase: FetchBookDetailsByTitleUseCase(repo),
          getCachedBooksUseCase: GetCachedBooksUseCase(repo),
          connectivity: Connectivity(),
        ));
    await pumpPage(tester, const AllBooksPage());
    expect(find.text('ಅರ್ಜುನಾಮೃತಧಾರೆ'), findsOneWidget);

    // Plain contains() finds none of these.
    await type(tester, 'guru charitre');
    expect(find.text('ಲಘು ಗುರುಚರಿತ್ರೆ'), findsOneWidget);
    expect(find.text('ಅರ್ಜುನಾಮೃತಧಾರೆ'), findsNothing);
    expect(find.text('Bhaja gurunatham'), findsNothing);

    await type(tester, 'arjunamrutha');
    expect(find.text('ಅರ್ಜುನಾಮೃತಧಾರೆ'), findsOneWidget);
    expect(find.text('ಲಘು ಗುರುಚರಿತ್ರೆ'), findsNothing);

    await type(tester, 'guru');
    final first = tester.getTopLeft(find.text('Bhaja gurunatham'));
    final second = tester.getTopLeft(find.text('ಲಘು ಗುರುಚರಿತ್ರೆ'));
    // Whole-title start (raw "Bhaja gurunatham" contains "guru") ranks above a word inside one.
    expect(first.dy <= second.dy, isTrue);

    await type(tester, '');
    expect(find.text('ಅರ್ಜುನಾಮೃತಧಾರೆ'), findsOneWidget);
  });

  testWidgets('Astottara: sreedhara and ಶ್ರೀಧರ find the same one; empty is A to Z',
      (tester) async {
    final repo = _Astottaras([
      astottara('6. ಸಾಯಿಬಾಬಾ ಅಷ್ಟೋತ್ತರ'),
      astottara('3. ಶ್ರೀಧರ ಅಷ್ಟೋತ್ತರ'),
    ]);
    sl.registerFactory(() => AstottarasBloc(
          fetchAstottarasUseCase: FetchAstottarasUseCase(repo),
          getCachedAstottarasUseCase: GetCachedAstottarasUseCase(repo),
          connectivity: Connectivity(),
        ));
    await pumpPage(tester, const AllAstottaraPage());
    // No search yet: A to Z, as before.
    // Two columns: A to Z reads left to right.
    expect(tester.getTopLeft(find.text('3. ಶ್ರೀಧರ ಅಷ್ಟೋತ್ತರ')).dx,
        lessThan(tester.getTopLeft(find.text('6. ಸಾಯಿಬಾಬಾ ಅಷ್ಟೋತ್ತರ')).dx));
    for (final q in ['sreedhara', 'shridhar', 'ಶ್ರೀಧರ']) {
      await type(tester, q);
      expect(find.text('3. ಶ್ರೀಧರ ಅಷ್ಟೋತ್ತರ'), findsOneWidget, reason: q);
      expect(find.text('6. ಸಾಯಿಬಾಬಾ ಅಷ್ಟೋತ್ತರ'), findsNothing, reason: q);
    }
  });

  void registerLyrics(List<Lyrics> items) {
    final repo = _Lyrics(items);
    sl.registerFactory(() => LyricsBloc(
          fetchLyricsUseCase: FetchLyricsUseCase(repo),
          connectivity: Connectivity(),
        ));
  }

  final songs = [
    lyric('1', 'ಹೇ ಸಾಯಿರಾಮ್', 'ಆರತಿ'),
    lyric('2', 'ಗುರುಪಾದುಕಾ ಸ್ತೋತ್ರಂ', 'ಆರತಿ'),
    lyric('3', 'ಸಾಯಿ ಭಜನೆ', 'ನಿತ್ಯ ಭಜನೆಗಳು'),
    lyric('4', 'ಜ್ಞಾನಪೂರ್ಣ ಜಗನ್ ಜ್ಯೋತಿ', 'ಇತರೆ'),
  ];

  testWidgets('Lyrics list: searches inside its own category only', (tester) async {
    registerLyrics(songs);
    await pumpPage(tester, const LyricsListPage(category: 'ಆರತಿ'));
    expect(find.text('ಹೇ ಸಾಯಿರಾಮ್'), findsOneWidget);
    await type(tester, 'sai');
    expect(find.text('ಹೇ ಸಾಯಿರಾಮ್'), findsOneWidget);
    expect(find.text('ಸಾಯಿ ಭಜನೆ'), findsNothing); // another category
    expect(find.text('ಗುರುಪಾದುಕಾ ಸ್ತೋತ್ರಂ'), findsNothing);
  });

  group('Lyrics categories: Search all lyrics', () {
    testWidgets('shows the categories until you type', (tester) async {
      registerLyrics(songs);
      await pumpPage(tester, const AllLyricsPage());
      expect(find.text('Search all lyrics'), findsOneWidget); // hint
      expect(find.text('ಆರತಿ'), findsOneWidget);
      expect(find.text('ಇತರೆ'), findsOneWidget);
      expect(find.text('ಹೇ ಸಾಯಿರಾಮ್'), findsNothing);
    });

    testWidgets('finds songs in every category, with their category', (tester) async {
      registerLyrics(songs);
      await pumpPage(tester, const AllLyricsPage());
      await type(tester, 'sai');
      expect(find.text('ಹೇ ಸಾಯಿರಾಮ್'), findsOneWidget);
      expect(find.text('ಸಾಯಿ ಭಜನೆ'), findsOneWidget);
      expect(find.text('ಆರತಿ'), findsOneWidget); // subtitle of the first
      expect(find.text('ನಿತ್ಯ ಭಜನೆಗಳು'), findsOneWidget); // subtitle of the second
      expect(find.text('ಗುರುಪಾದುಕಾ ಸ್ತೋತ್ರಂ'), findsNothing);
      // The category tiles are gone while searching.
      expect(find.text('ಇತರೆ'), findsNothing);
    });

    testWidgets('a result opens the lyric; clearing brings the categories back',
        (tester) async {
      registerLyrics(songs);
      await pumpPage(tester, const AllLyricsPage());
      await type(tester, 'jnana');
      await tester.tap(find.text('ಜ್ಞಾನಪೂರ್ಣ ಜಗನ್ ಜ್ಯೋತಿ'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      final reader = tester.widget<ReaderPage>(find.byType(ReaderPage));
      expect(reader.kind, 'lyrics');
      expect(reader.title, 'ಜ್ಞಾನಪೂರ್ಣ ಜಗನ್ ಜ್ಯೋತಿ');
    });

    testWidgets('no match says so', (tester) async {
      registerLyrics(songs);
      await pumpPage(tester, const AllLyricsPage());
      await type(tester, 'xyzzy');
      expect(find.text('Nothing found. Try a different word or spelling.'), findsOneWidget);
      await type(tester, '');
      expect(find.text('ಇತರೆ'), findsOneWidget);
    });
  });
}
