import 'dart:convert';
import 'dart:typed_data';

import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_bloc.dart';
import 'package:arjun_guruji/features/Audiobooks/data/audiobook_catalog.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/audiobook_progress.dart';
import 'package:arjun_guruji/features/Settings/data/datasource/settings_local_ds.dart';
import 'package:arjun_guruji/features/Settings/data/repository/settings_repository_impl.dart';
import 'package:arjun_guruji/features/Settings/domain/usecases/get_settings_usecase.dart';
import 'package:arjun_guruji/features/Settings/domain/usecases/save_settings_usecase.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../AudioPlayer/fakes.dart';

/// A tiny book: three chapters of 100 s. Chapter 0 has [sentences] sentences of 4 s
/// ("Sentence 0." ...), one verse, and a heading; chapter 1 and 2 have three each.
class FakeBookBundle extends CachingAssetBundle {
  final int sentences;
  FakeBookBundle({this.sentences = 12});

  Map<String, dynamic> _chapter(int n, int count) => {
        'segments': [
          {'start': 0.0, 'end': 3.0, 'role': 'H', 'text': 'Heading $n'},
          for (var i = 0; i < count; i++)
            if (i == 2 && n == 0)
              {
                'start': 4.0 + i * 4,
                'end': 7.0 + i * 4,
                'role': 'V',
                'text': 'Verse a | Verse b ||',
              }
            else
              {
                'start': 4.0 + i * 4,
                'end': 7.0 + i * 4,
                'role': 'N',
                'text': 'Sentence $n-$i. ${'word ' * 25}'.trim(),
              },
        ],
      };

  String _json(String key) {
    if (key.endsWith('index.json')) {
      return jsonEncode({
        'book': 'ಗುರುದಾರಿ',
        'chapters': [
          for (var n = 0; n < 3; n++)
            {
              'chapter': n,
              'title': 'Title $n',
              'audio': 'chap$n.mp3',
              'timestamps': 'chap$n.json',
              'duration': 100.0,
            },
        ],
      });
    }
    final n = int.parse(RegExp(r'chap(\d)\.json').firstMatch(key)!.group(1)!);
    return jsonEncode(_chapter(n, n == 0 ? sentences : 3));
  }

  @override
  Future<ByteData> load(String key) async {
    final bytes = Uint8List.fromList(utf8.encode(_json(key)));
    return ByteData.sublistView(bytes);
  }
}

class UiRig {
  final FakeAudioEngine engine = FakeAudioEngine();
  final MemoryBox box = MemoryBox();
  final MemoryBox settingsBox = MemoryBox();
  late final GlobalAudioPlayerBloc player =
      GlobalAudioPlayerBloc(settingsBox: box, engine: engine);
  late final AudiobookProgressStore store = AudiobookProgressStore(MemoryBox());
  late final AudiobookCatalog catalog;
  late final SettingsBloc settings;

  UiRig({int sentences = 12}) {
    catalog = AudiobookCatalog(
        bundle: FakeBookBundle(sentences: sentences),
        folder: 'assets/audiobooks/gurudaari');
    final repo =
        SettingsRepositoryImpl(SettingsLocalDataSourceImpl(settingsBox));
    settings = SettingsBloc(
      getSettingsUseCase: GetSettingsUseCase(repo),
      saveSettingsUseCase: SaveSettingsUseCase(repo),
    );
  }

  Widget app(Widget home) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: player),
          BlocProvider.value(value: settings),
        ],
        child: MaterialApp(home: home),
      );

  Future<void> dispose() async {
    await player.close();
    await settings.close();
  }
}
