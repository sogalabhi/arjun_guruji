import 'package:arjun_guruji/core/i18n/language_cubit.dart';
import 'package:arjun_guruji/core/i18n/tr.dart';
import 'package:flutter_test/flutter_test.dart';

import 'language_harness.dart';

void main() {
  group('first run', () {
    test('follows the phone: Kannada when its first language is Kannada, else English', () {
      expect(pickLanguage(null, ['kn']), 'kn');
      expect(pickLanguage(null, ['kn-IN', 'en-IN']), 'kn');
      expect(pickLanguage(null, ['KN_in']), 'kn');
      expect(pickLanguage(null, ['en-IN', 'kn-IN']), 'en');
      expect(pickLanguage(null, ['hi']), 'en');
      expect(pickLanguage(null, []), 'en');
    });

    test('a saved choice always wins', () {
      expect(pickLanguage('en', ['kn']), 'en');
      expect(pickLanguage('kn', ['en']), 'kn');
      expect(pickLanguage('fr', ['kn']), 'kn'); // nonsense is ignored
    });

    test('the cubit starts from the phone and does not save until the user chooses', () {
      final box = MemoryBox();
      final cubit = LanguageCubit(box, deviceLanguageCodes: ['kn']);
      expect(cubit.state.lang, 'kn');
      expect(box.data, isEmpty);
    });
  });

  group('choosing', () {
    test('switches at once and is kept for next time', () async {
      final box = MemoryBox();
      final cubit = LanguageCubit(box, deviceLanguageCodes: ['kn']);
      await cubit.choose('en');
      expect(cubit.state.lang, 'en');
      expect(box.data['language'], 'en');

      // The next start: the saved English beats the Kannada phone.
      final next = LanguageCubit(box, deviceLanguageCodes: ['kn']);
      expect(next.state.lang, 'en');
    });

    test('toggle goes to the other language; unknown languages are ignored', () async {
      final cubit = LanguageCubit(MemoryBox());
      expect(cubit.state.lang, 'en');
      await cubit.toggle();
      expect(cubit.state.lang, 'kn');
      await cubit.toggle();
      expect(cubit.state.lang, 'en');
      await cubit.choose('fr');
      expect(cubit.state.lang, 'en');
    });
  });
}
