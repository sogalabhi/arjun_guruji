import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive/hive.dart';

import 'tr.dart';

/// The app-wide language, saved in the settings box. The first run (nothing
/// saved yet) follows the phone's language but does not save it, so a later
/// change of the phone language is still followed until the user chooses.
class LanguageCubit extends Cubit<Tr> {
  LanguageCubit(this._box, {List<String> deviceLanguageCodes = const []})
      : super(Tr(pickLanguage(_box.get(storageKey) as String?, deviceLanguageCodes)));

  static const storageKey = 'language';
  final Box _box;

  Future<void> choose(String lang) async {
    if (!supportedLanguages.contains(lang)) return;
    await _box.put(storageKey, lang);
    emit(Tr(lang));
  }

  /// The other language, for the Home button.
  Future<void> toggle() => choose(state.isKannada ? 'en' : 'kn');
}
