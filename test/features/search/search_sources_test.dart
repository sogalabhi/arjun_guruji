import 'package:arjun_guruji/core/reader/reader_page.dart';
import 'package:arjun_guruji/features/Astottaras/domain/entity/astottara.dart';
import 'package:arjun_guruji/features/Astottaras/domain/repository/astottaras_repository.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/entity/category.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/repository/audio_repository.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/usecases/audio_usecase.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_bloc.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/pages/audio_player_page.dart';
import 'package:arjun_guruji/features/Books/domain/entity/book.dart';
import 'package:arjun_guruji/features/Books/domain/repository/books_repository.dart';
import 'package:arjun_guruji/features/Lyrics/domain/entity/lyrics.dart';
import 'package:arjun_guruji/features/Lyrics/domain/repository/lyrics_repository.dart';
import 'package:arjun_guruji/features/Search/data/search_sources.dart';
import 'package:arjun_guruji/features/Search/presentation/pages/search_page.dart';
import 'package:arjun_guruji/features/Settings/data/datasource/settings_local_ds.dart';
import 'package:arjun_guruji/features/Settings/data/repository/settings_repository_impl.dart';
import 'package:arjun_guruji/features/Settings/domain/usecases/get_settings_usecase.dart';
import 'package:arjun_guruji/features/Settings/domain/usecases/save_settings_usecase.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_bloc.dart';
import 'package:arjun_guruji/injection_container.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../AudioPlayer/fakes.dart';

class _Books implements BookRepository {
  List<Book> cached;
  Either<String, List<Book>> remote;
  _Books(this.cached, this.remote);
  @override
  List<Book> getCachedBooks() => cached;
  @override
  Future<Either<String, List<Book>>> fetchAllBooks() async => remote;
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
  final List<Lyrics> cached;
  int fetches = 0;
  _Lyrics(this.cached);
  @override
  List<Lyrics> getCachedLyrics() => cached;
  @override
  Future<Either<String, List<Lyrics>>> fetchAllLyrics() async {
    fetches++;
    return Right(cached);
  }
}

class _Audio implements AudioRepository {
  final Either<String, List<CategoryEntity>> result;
  _Audio(this.result);
  @override
  Future<Either<String, List<CategoryEntity>>> fetchCategoriesWithAudios() async => result;
}

Book htmlBook(String title) => Book(
      title: title,
      imageUrl: '',
      bookType: 'html',
      htmlContent: '<p>Body of $title</p>',
    );

void register({
  List<Book>? cachedBooks,
  Either<String, List<Book>>? books,
  List<Astottara>? astottaras,
  List<Lyrics>? lyrics,
  Either<String, List<CategoryEntity>>? audio,
}) {
  sl.registerSingleton<BookRepository>(
      _Books(cachedBooks ?? [htmlBook('ಸಾಯಿ ಚರಿತ್ರೆ')], books ?? Right(cachedBooks ?? [htmlBook('ಸಾಯಿ ಚರಿತ್ರೆ')])));
  sl.registerSingleton<AstottaraRepository>(_Astottaras(astottaras ??
      [Astottara(title: '6. ಸಾಯಿಬಾಬಾ ಅಷ್ಟೋತ್ತರ', imageUrl: '', content: '<p>Namah</p>')]));
  sl.registerSingleton<LyricsRepository>(_Lyrics(lyrics ??
      [Lyrics(docId: 'l1', title: 'ಹೇ ಸಾಯಿರಾಮ್', category: 'ಆರತಿ', content: '<p>Lines</p>')]));
  sl.registerSingleton<FetchAudioUseCase>(FetchAudioUseCase(_Audio(audio ??
      Right([
        fakeCategory(audios: [fakeTrack(1, title: 'Sai Baba Arati'), fakeTrack(2, title: 'Other')]),
      ])))); 
}

late FakeAudioEngine engine;
late GlobalAudioPlayerBloc audioBloc;

Future<void> pumpDefault(WidgetTester tester) async {
  tester.view.physicalSize = const Size(412, 892);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  engine = FakeAudioEngine();
  audioBloc = makeBloc(engine, MemoryBox());
  addTearDown(audioBloc.close);
  final settingsRepo = SettingsRepositoryImpl(SettingsLocalDataSourceImpl(MemoryBox()));
  final settings = SettingsBloc(
    getSettingsUseCase: GetSettingsUseCase(settingsRepo),
    saveSettingsUseCase: SaveSettingsUseCase(settingsRepo),
  );
  addTearDown(settings.close);
  await tester.pumpWidget(MultiBlocProvider(
    providers: [
      BlocProvider.value(value: audioBloc),
      BlocProvider.value(value: settings),
    ],
    child: const MaterialApp(home: SearchPage()),
  ));
  await tester.pump();
  await tester.pump();
  await tester.enterText(find.byType(TextField), 'sai');
  await tester.pump();
}

void main() {
  setUp(() async => sl.reset());
  tearDown(() async => sl.reset());

  testWidgets('the real sources give every section its label', (tester) async {
    register();
    await pumpDefault(tester);
    expect(find.text('Book'), findsOneWidget);
    expect(find.text('Astottara'), findsOneWidget);
    expect(find.text('Audio · Arati'), findsOneWidget);
    expect(find.text('Lyrics · ಆರತಿ'), findsOneWidget);
    expect(find.text('4 results'), findsOneWidget);
    expect(find.text('Other'), findsNothing);
  });

  testWidgets('a book result opens the book', (tester) async {
    register();
    await pumpDefault(tester);
    await tester.tap(find.text('ಸಾಯಿ ಚರಿತ್ರೆ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    final reader = tester.widget<ReaderPage>(find.byType(ReaderPage));
    expect(reader.kind, 'book');
    expect(reader.title, 'ಸಾಯಿ ಚರಿತ್ರೆ');
  });

  testWidgets('an astottara result opens the astottara', (tester) async {
    register();
    await pumpDefault(tester);
    await tester.tap(find.text('6. ಸಾಯಿಬಾಬಾ ಅಷ್ಟೋತ್ತರ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    final reader = tester.widget<ReaderPage>(find.byType(ReaderPage));
    expect(reader.kind, 'astottara');
    expect(reader.content, '<p>Namah</p>');
  });

  testWidgets('an astottara with no text says so instead of opening', (tester) async {
    register(astottaras: [Astottara(title: 'ಸಾಯಿ ಅಷ್ಟೋತ್ತರ', imageUrl: '')]);
    await pumpDefault(tester);
    await tester.tap(find.text('ಸಾಯಿ ಅಷ್ಟೋತ್ತರ'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(ReaderPage), findsNothing);
    expect(find.text('This astottara has no text yet.'), findsOneWidget);
  });

  testWidgets('a lyric result opens the lyric', (tester) async {
    register();
    await pumpDefault(tester);
    await tester.tap(find.text('ಹೇ ಸಾಯಿರಾಮ್'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    final reader = tester.widget<ReaderPage>(find.byType(ReaderPage));
    expect(reader.kind, 'lyrics');
    expect(reader.content, '<p>Lines</p>');
  });

  testWidgets('an audio result plays that track and opens the player', (tester) async {
    register();
    await pumpDefault(tester);
    await tester.tap(find.text('Sai Baba Arati'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    final page = tester.widget<AudioPlayerPage>(find.byType(AudioPlayerPage));
    expect(page.index, 0);
    expect(page.category.audios[page.index].title, 'Sai Baba Arati');
    expect(engine.log, contains('load a1'));
  });

  testWidgets('offline: books and lyrics from the phone, audio says it could not load',
      (tester) async {
    register(books: const Left('No internet'), audio: const Left('No internet connection'));
    await pumpDefault(tester);
    expect(find.text('ಸಾಯಿ ಚರಿತ್ರೆ'), findsOneWidget);
    expect(find.text('ಹೇ ಸಾಯಿರಾಮ್'), findsOneWidget);
    expect(find.text('Could not load audio.'), findsOneWidget);
    expect(find.text('Could not load books.'), findsNothing);
  });

  testWidgets('lyrics come from the phone without a fresh download', (tester) async {
    register();
    await pumpDefault(tester);
    expect((sl<LyricsRepository>() as _Lyrics).fetches, 0);
  });

  test('the source list is where audiobooks will be added', () {
    register();
    expect(defaultSearchSources().map((s) => s.id), ['books', 'astottara', 'audio', 'lyrics']);
  });

  test('audio source gives each track its category', () async {
    register();
    final entries = await audioSource().load();
    expect(entries.map((e) => e.section), everyElement('Audio · Arati'));
    expect(entries.map((e) => e.title), ['Sai Baba Arati', 'Other']);
  });
}
