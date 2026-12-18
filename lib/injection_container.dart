import 'dart:ui' show PlatformDispatcher;
import 'package:arjun_guruji/core/i18n/language_cubit.dart';
import 'package:arjun_guruji/features/Astottaras/data/datasource/ast_remote_ds.dart';
import 'package:arjun_guruji/features/Astottaras/data/datasource/ast_local_ds.dart';
import 'package:arjun_guruji/features/Astottaras/data/model/astottara_model.dart';
import 'package:arjun_guruji/features/Astottaras/data/repository/astottara_repository_impl.dart';
import 'package:arjun_guruji/features/Astottaras/domain/repository/astottaras_repository.dart';
import 'package:arjun_guruji/features/Astottaras/domain/usecases/fetch_astottaras_usecase.dart';
import 'package:arjun_guruji/features/Astottaras/domain/usecases/get_cached_astottaras_usecase.dart';
import 'package:arjun_guruji/features/Astottaras/presentation/bloc/astottara_bloc.dart';
import 'package:arjun_guruji/features/AudioPlayer/data/datasource/audio_remote_datasource.dart';
import 'package:arjun_guruji/features/AudioPlayer/data/repository/audio_repository_impl.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/repository/audio_repository.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/usecases/audio_usecase.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/audio_bloc.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_bloc.dart';
import 'package:arjun_guruji/features/Audiobooks/data/audiobook_progress_recorder.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/audiobook_progress.dart';
import 'package:arjun_guruji/features/Books/data/datasource/books_remote_ds.dart';
import 'package:arjun_guruji/features/Books/data/datasource/books_local_ds.dart';
import 'package:arjun_guruji/features/Books/data/model/book_model.dart';
import 'package:arjun_guruji/features/Books/data/repository/books_repository_impl.dart';
import 'package:arjun_guruji/features/Books/domain/repository/books_repository.dart';
import 'package:arjun_guruji/features/Books/domain/usecases/books_usecase.dart';
import 'package:arjun_guruji/features/Books/domain/usecases/get_cached_books_usecase.dart';
import 'package:arjun_guruji/features/Books/presentation/bloc/books_bloc.dart';
import 'package:arjun_guruji/features/Lyrics/data/datasource/lyrics_remote_datastructure.dart';
import 'package:arjun_guruji/features/Lyrics/data/model/lyrics_model.dart';
import 'package:arjun_guruji/features/Lyrics/data/repository/lyrics_repository_impl.dart';
import 'package:arjun_guruji/features/Lyrics/domain/repository/lyrics_repository.dart';
import 'package:arjun_guruji/features/Lyrics/domain/usecases/fetch_astottaras_usecase.dart';
import 'package:arjun_guruji/features/Lyrics/presentation/bloc/lyrics_bloc.dart';
import 'package:arjun_guruji/features/Notifications/data/datasource/notifications_remote_ds.dart';
import 'package:arjun_guruji/features/Notifications/domain/repository/notifications_repository.dart';
import 'package:arjun_guruji/features/Notifications/data/repository/notifications_repository_impl.dart';
import 'package:arjun_guruji/features/Notifications/domain/usecases/fetch_notifications_usecase.dart';
import 'package:arjun_guruji/core/links/app_link_navigator.dart';
import 'package:arjun_guruji/core/links/deep_link_service.dart';
import 'package:arjun_guruji/core/notifications/push_permission.dart';
import 'package:arjun_guruji/core/notifications/push_service.dart';
import 'package:arjun_guruji/features/Notifications/data/notification_seen_store.dart';
import 'package:arjun_guruji/features/Notifications/presentation/bloc/notification_badge_cubit.dart';
import 'package:arjun_guruji/features/Notifications/presentation/bloc/notification_bloc.dart' as user_notification;
import 'package:arjun_guruji/features/Settings/data/datasource/settings_local_ds.dart';
import 'package:arjun_guruji/features/Settings/data/repository/settings_repository_impl.dart';
import 'package:arjun_guruji/features/Settings/domain/repository/settings_repository.dart';
import 'package:arjun_guruji/features/Settings/domain/usecases/get_settings_usecase.dart';
import 'package:arjun_guruji/features/Settings/domain/usecases/save_settings_usecase.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_bloc.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'package:arjun_guruji/features/EventManagement/data/datasource/events_remote_datastructure.dart' as em_remote;
import 'package:arjun_guruji/features/EventManagement/data/datasource/events_local_ds.dart' as em_local;
import 'package:arjun_guruji/features/EventManagement/data/model/events_model.dart' as em_model;
import 'package:arjun_guruji/features/EventManagement/data/repository/events_repository_impl.dart' as em_repo_impl;
import 'package:arjun_guruji/features/EventManagement/domain/repository/events_repository.dart' as em_repo;
import 'package:arjun_guruji/features/EventManagement/presentation/bloc/event_bloc.dart' as em_bloc;

final GetIt sl = GetIt.instance;

void setupLocator() {
  // Register Connectivity
  sl.registerLazySingleton<Connectivity>(() => Connectivity());

  //Firebase
  sl.registerLazySingleton(() => FirebaseFirestore.instance);

  books();
  astottaras();
  audio();
  audiobooks();
  lyrics();
  eventManagement();
  notifications();
  settings();
}

void books() async {
  // Register Hive Box instance first
  final Box<BookModel> booksBox = await Hive.openBox<BookModel>('booksBox');
  sl.registerLazySingleton<Box<BookModel>>(() => booksBox);

  // Register local data source
  sl.registerLazySingleton<BooksLocalDataSource>(
    () => BooksLocalDataSourceImpl(booksBox: sl()),
  );

  sl.registerLazySingleton<BookRepository>(
    () => BooksRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
    ),
  );

  sl.registerLazySingleton<BooksRemoteDataSource>(
      () => BooksRemoteDataSourceImpl(firestore: sl()));

  sl.registerFactory(() => FetchBooksUseCase(sl()));
  sl.registerFactory(() => FetchBookSummariesUseCase(sl()));
  sl.registerFactory(() => FetchBookDetailsByTitleUseCase(sl()));
  sl.registerFactory(() => GetCachedBooksUseCase(sl()));
 
  sl.registerFactory(() => BooksBloc(
        fetchAllBooksUseCase: sl(),
        fetchBookSummariesUseCase: sl(),
        fetchBookDetailsByTitleUseCase: sl(),
        getCachedBooksUseCase: sl(),
        connectivity: sl(),
      ));
}

void astottaras() async {
  // Register Hive Box instance first
  final Box<AstottaraModel> astottaraBox =
      await Hive.openBox<AstottaraModel>('astottarasBox');
  sl.registerLazySingleton<Box<AstottaraModel>>(() => astottaraBox);

  // Register local data source
  sl.registerLazySingleton<AstottarasLocalDataSource>(
    () => AstottarasLocalDataSourceImpl(astottaraBox: sl()),
  );

  sl.registerLazySingleton<AstottaraRepository>(
    () => AstottarasRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
    ),
  );

  sl.registerLazySingleton<AstottarasRemoteDataSource>(
      () => AstottarasRemoteDataSourceImpl(firestore: sl()));

  sl.registerFactory(() => FetchAstottarasUseCase(sl()));
  sl.registerFactory(() => GetCachedAstottarasUseCase(sl()));
 
  sl.registerFactory(() => AstottarasBloc(
      fetchAstottarasUseCase: sl(), getCachedAstottarasUseCase: sl(), connectivity: sl()));
}

void audio() async {
  sl.registerLazySingleton<AudioRepository>(
    () => AudioRepositoryImpl(
      remoteDataSource: sl(),
    ),
  );

  sl.registerLazySingleton<AudioRemoteDataSource>(
      () => AudioRemoteDataSourceImpl(firestore: sl()));

  sl.registerFactory(() => FetchAudioUseCase(sl()));

  sl.registerFactory(
      () => AudioBloc(fetchAudioUseCase: sl()));

  sl.registerLazySingleton(() {
    final bloc =
        GlobalAudioPlayerBloc(settingsBox: sl(instanceName: 'settingsBox'));
    // Audiobook places are saved wherever the chapter plays (see Audiobooks).
    AudiobookProgressRecorder(sl()).attach(bloc);
    return bloc;
  });
}

void audiobooks() {
  sl.registerLazySingleton(
      () => AudiobookProgressStore(sl(instanceName: 'settingsBox')));
}

void lyrics() async {
  sl.registerLazySingleton<LyricsRepository>(
    () => LyricsRepositoryImpl(
      remoteDataSource: sl(),
    ),
  );

  sl.registerLazySingleton<LyricsRemoteDataSource>(
      () => LyricsRemoteDataSourceImpl(firestore: sl()));

  sl.registerFactory(() => FetchLyricsUseCase(sl()));

  // Register Hive Box instance
  final Box<LyricsModel> lyricsBox =
      await Hive.openBox<LyricsModel>('lyricsBox');
  sl.registerLazySingleton<Box<LyricsModel>>(() => lyricsBox);

  sl.registerFactory(() => LyricsBloc(
      fetchLyricsUseCase: sl(), connectivity: sl()));
}

void eventManagement() async {
  // Register Hive Box instance first
  final Box<em_model.EventModel> eventsBox =
      await Hive.openBox<em_model.EventModel>('eventsBox');
  sl.registerLazySingleton<Box<em_model.EventModel>>(() => eventsBox);

  // Register local datasource
  sl.registerLazySingleton<em_local.EventsLocalDataSource>(
    () => em_local.EventsLocalDataSourceImpl(eventsBox: sl()),
  );

  // Register remote datasource
  sl.registerLazySingleton<em_remote.EventRemoteDataSource>(
    () => em_remote.EventRemoteDataSourceImpl(sl()),
  );

  // Register repository
  sl.registerLazySingleton<em_repo.EventsRepository>(
    () => em_repo_impl.EventsRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
    ),
  );

  // Register Bloc
  sl.registerFactory<em_bloc.EventBloc>(
    () => em_bloc.EventBloc(repository: sl()),
  );
}

void notifications() {
  sl.registerLazySingleton<NotificationsRemoteDataSource>(
    () => NotificationsRemoteDataSource(firestoreInstance: sl()),
  );
  sl.registerLazySingleton<NotificationsRepository>(
    () => NotificationsRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => FetchNotificationsUseCase(sl()));
  sl.registerFactory(() => user_notification.NotificationBloc(sl()));
  sl.registerLazySingleton(() => NotificationSeenStore());
  sl.registerFactory(() => NotificationBadgeCubit(sl(), sl()));
  sl.registerLazySingleton(() => AppLinkNavigator());
  sl.registerLazySingleton(() => DeepLinkService(sl()));
  sl.registerLazySingleton(() => PushPermissionService());
  sl.registerLazySingleton(() => PushService(sl()));
}

void settings() {
  final settingsBox = Hive.box('settingsBox');
  sl.registerLazySingleton<Box>(() => settingsBox, instanceName: 'settingsBox');

  // English / Kannada. The first run follows the phone's language.
  sl.registerLazySingleton(() => LanguageCubit(
        settingsBox,
        deviceLanguageCodes: PlatformDispatcher.instance.locales
            .map((l) => l.languageCode)
            .toList(),
      ));

  sl.registerLazySingleton<SettingsLocalDataSource>(
    () => SettingsLocalDataSourceImpl(sl(instanceName: 'settingsBox')),
  );

  sl.registerLazySingleton<SettingsRepository>(
    () => SettingsRepositoryImpl(sl()),
  );

  sl.registerLazySingleton(() => GetSettingsUseCase(sl()));
  sl.registerLazySingleton(() => SaveSettingsUseCase(sl()));

  sl.registerLazySingleton(() => SettingsBloc(
        getSettingsUseCase: sl(),
        saveSettingsUseCase: sl(),
      ));
}
