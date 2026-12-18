import 'package:arjun_guruji/core/usecases/usecase.dart';
import 'package:arjun_guruji/features/Astottaras/domain/entity/astottara.dart';
import 'package:arjun_guruji/features/Astottaras/domain/repository/astottaras_repository.dart';
import 'package:arjun_guruji/features/Astottaras/presentation/open_astottara.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/usecases/audio_usecase.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_bloc.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_event.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/pages/audio_player_page.dart';
import 'package:arjun_guruji/features/Books/domain/entity/book.dart';
import 'package:arjun_guruji/features/Books/domain/repository/books_repository.dart';
import 'package:arjun_guruji/features/Books/presentation/open_book.dart';
import 'package:arjun_guruji/features/Lyrics/domain/entity/lyrics.dart';
import 'package:arjun_guruji/features/Lyrics/domain/lyrics_category_image.dart';
import 'package:arjun_guruji/features/Lyrics/domain/repository/lyrics_repository.dart';
import 'package:arjun_guruji/features/Lyrics/presentation/open_lyric.dart';
import 'package:arjun_guruji/features/Search/domain/search_source.dart';
import 'package:arjun_guruji/injection_container.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Everything the Search screen looks through, in the order that breaks ties
/// between equally good matches.
///
/// Audiobook chapters (a separate branch) are added here, as one more
/// [SearchSource] whose entries open the chapter in its own screen.
List<SearchSource> defaultSearchSources() => [
      booksSource(),
      astottaraSource(),
      audioSource(),
      lyricsSource(),
    ];

T _orThrow<T>(Either<String, T> result) =>
    result.fold((message) => throw Exception(message), (value) => value);

SearchSource booksSource() {
  final repository = sl<BookRepository>();
  List<SearchEntry> entries(List<Book> books) => [
        for (final b in books)
          SearchEntry(
            key: 'book/${b.title}',
            title: b.title,
            section: 'Book',
            icon: Icons.menu_book_rounded,
            imageUrl: b.imageUrl,
            imageBytes: b.imageBytes,
            open: (context) => openBook(context, b),
          ),
      ];
  return SearchSource(
    id: 'books',
    label: 'books',
    cached: () => entries(repository.getCachedBooks()),
    load: () async => entries(_orThrow(await repository.fetchAllBooks())),
  );
}

SearchSource astottaraSource() {
  final repository = sl<AstottaraRepository>();
  List<SearchEntry> entries(List<Astottara> astottaras) => [
        for (final a in astottaras)
          SearchEntry(
            key: 'astottara/${a.title}',
            title: a.title,
            section: 'Astottara',
            icon: Icons.auto_stories_rounded,
            imageUrl: a.imageUrl,
            imageBytes: a.imageBytes,
            open: (context) {
              if (a.content == null) {
                ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(
                  content: Text('This astottara has no text yet.',
                      style: TextStyle(fontSize: 16)),
                ));
                return;
              }
              openAstottara(context, a);
            },
          ),
      ];
  return SearchSource(
    id: 'astottara',
    label: 'astottaras',
    cached: () => entries(repository.getCachedAstottaras()),
    load: () async => entries(_orThrow(await repository.fetchAllAstottaras())),
  );
}

/// Audio has no cache on the phone: offline, this source fails and the rest
/// still work. A track opens the way the audio list opens it: it starts
/// playing and the player screen comes up.
SearchSource audioSource() {
  final fetch = sl<FetchAudioUseCase>();
  return SearchSource(
    id: 'audio',
    label: 'audio',
    load: () async {
      final categories = _orThrow(await fetch(NoParams()));
      return [
        for (final category in categories)
          for (var i = 0; i < category.audios.length; i++)
            SearchEntry(
              key: 'audio/${category.id}/${category.audios[i].id}',
              title: category.audios[i].displayTitle,
              section: 'Audio · ${category.name}',
              icon: Icons.music_note_rounded,
              imageUrl: category.audios[i].imageUrl.isNotEmpty
                  ? category.audios[i].imageUrl
                  : category.imageUrl,
              open: (context) {
                context
                    .read<GlobalAudioPlayerBloc>()
                    .add(PlayAudio(category: category, index: i));
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AudioPlayerPage(category: category, index: i),
                  ),
                );
              },
            ),
      ];
    },
  );
}

/// The Lyrics list re-downloads every picture whenever it loads, so search
/// uses what is on the phone and only loads when there is nothing yet.
SearchSource lyricsSource() {
  final repository = sl<LyricsRepository>();
  List<SearchEntry> entries(List<Lyrics> lyrics) => [
        for (final l in lyrics)
          SearchEntry(
            key: 'lyrics/${l.docId}',
            title: l.title,
            section: 'Lyrics · ${l.category}',
            icon: Icons.lyrics_rounded,
            imageUrl: lyricsCategoryImage(l.category),
            open: (context) => openLyric(context, l),
          ),
      ];
  return SearchSource(
    id: 'lyrics',
    label: 'lyrics',
    cached: () => entries(repository.getCachedLyrics()),
    refreshWhenCached: false,
    load: () async => entries(_orThrow(await repository.fetchAllLyrics())),
  );
}
