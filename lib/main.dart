import 'package:arjun_guruji/features/Astottaras/data/model/astottara_model.dart';
import 'package:arjun_guruji/features/Books/data/model/book_model.dart';
import 'package:arjun_guruji/features/Lyrics/data/model/lyrics_model.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_bloc.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/widgets/now_playing_snackbar.dart';
import 'package:arjun_guruji/core/notifications/push_service.dart';
import 'package:arjun_guruji/core/i18n/language_cubit.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';
import 'package:arjun_guruji/core/i18n/tr.dart';
import 'package:arjun_guruji/injection_container.dart';
import 'package:arjun_guruji/screens/splash_screen.dart';
import 'package:arjun_guruji/core/motion/page_transitions.dart';
import 'package:arjun_guruji/core/widgets/connectivity_listner.dart';
import 'package:arjun_guruji/core/services/connectivity_service.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_bloc.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_event.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:arjun_guruji/core/links/deep_link_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:arjun_guruji/features/EventManagement/data/model/events_model.dart';
import 'package:arjun_guruji/features/EventManagement/data/model/activities_model.dart';

class Uint8ListAdapter extends TypeAdapter<Uint8List> {
  @override
  final int typeId = 100;

  @override
  Uint8List read(BinaryReader reader) {
    final length = reader.readInt();
    return reader.readByteList(length);
  }

  @override
  void write(BinaryWriter writer, Uint8List obj) {
    writer.writeInt(obj.length);
    writer.writeByteList(obj);
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive
  await Hive.initFlutter();
  Hive.registerAdapter(BookModelAdapter());
  Hive.registerAdapter(AstottaraModelAdapter());
  Hive.registerAdapter(LyricsModelAdapter());
  Hive.registerAdapter(EventModelAdapter());
  Hive.registerAdapter(ActivityModelAdapter());
  Hive.registerAdapter(Uint8ListAdapter());
  await Hive.openBox('interestedBox');
  await Hive.openBox('settingsBox');

  // Set up dependency injection
  setupLocator();

  // Initialize Firebase
  await Firebase.initializeApp();

  // Push messages: channel, foreground display, taps. The permission is asked
  // later, from Home, once the user has seen the app.
  final push = sl<PushService>();
  await push.init();

  // Initialize JustAudioBackground
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.ryanheise.bg_demo.channel.audio',
    androidNotificationChannelName: 'Audio playback',
    androidNotificationOngoing: true,
    androidNotificationIcon: 'drawable/ic_stat_notify',
  );

  runApp(const MyApp());

  // A push that launched the app is opened once Home is on screen.
  WidgetsBinding.instance.addPostFrameCallback((_) => push.handleLaunch());

  // Website links (arjunguruji.vercel.app/events/...) opened in the app; they
  // also wait for Home.
  sl<DeepLinkService>().start();
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    // Configure status bar
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
    );

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => sl<SettingsBloc>()..add(LoadSettings()),
        ),
        BlocProvider(
          create: (_) => sl<GlobalAudioPlayerBloc>(),
        ),
        BlocProvider<LanguageCubit>.value(value: sl<LanguageCubit>()),
      ],
      // The language sits above MaterialApp so every screen and dialog sees it.
      child: BlocBuilder<LanguageCubit, Tr>(
        builder: (context, tr) => LanguageScope(
          tr: tr,
          child: MaterialApp(
            navigatorKey: ConnectivityService.navigatorKey,
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              primarySwatch: Colors.amber,
              visualDensity: VisualDensity.adaptivePlatformDensity,
              fontFamily: tr.isKannada ? 'notosanskannada' : 'poppins',
              primaryColor: const Color.fromARGB(255, 1, 0, 54),
              hintColor: const Color.fromARGB(255, 51, 47, 255),
              appBarTheme: const AppBarTheme(
                systemOverlayStyle: SystemUiOverlayStyle(
                  statusBarColor: Colors.transparent,
                  statusBarIconBrightness: Brightness.light,
                  statusBarBrightness: Brightness.dark,
                ),
              ),
              // iOS keeps its native transition so swipe-back still works.
              pageTransitionsTheme: const PageTransitionsTheme(
                builders: {
                  TargetPlatform.android: MotionPageTransitionsBuilder(),
                  TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
                },
              ),
            ),
            builder: (context, child) => Stack(
              children: [
                ConnectivityListener(child: child ?? const SizedBox()),
                const GlobalNowPlayingOverlay(),
              ],
            ),
            home: const SplashScreen(),
          ),
        ),
      ),
    );
  }
}
