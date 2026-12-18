import 'package:arjun_guruji/core/i18n/language_button.dart';
import 'package:arjun_guruji/core/i18n/language_cubit.dart';
import 'package:arjun_guruji/core/notifications/push_permission.dart';
import 'package:arjun_guruji/core/widgets/gradient_app_bar.dart';
import 'package:arjun_guruji/features/Home/presentation/widgets/home_page_content.dart';
import 'package:arjun_guruji/features/Settings/domain/entity/settings_entity.dart';
import 'package:arjun_guruji/features/Settings/domain/repository/settings_repository.dart';
import 'package:arjun_guruji/features/Settings/domain/usecases/get_settings_usecase.dart';
import 'package:arjun_guruji/features/Settings/domain/usecases/save_settings_usecase.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_bloc.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_event.dart';
import 'package:arjun_guruji/features/Settings/presentation/pages/settings_page.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../push_permission_test.dart' show FakeGateway;
import 'language_harness.dart';

class _Repo implements SettingsRepository {
  SettingsEntity settings = SettingsEntity.initial();

  @override
  Future<Either<String, SettingsEntity>> getSettings() async => Right(settings);

  @override
  Future<Either<String, void>> saveSettings(SettingsEntity s) async {
    settings = s;
    return const Right(null);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'Arjun Guruji',
      packageName: 'x',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  void phone(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  group('Home', () {
    Widget home(LanguageCubit cubit) => languageApp(
          cubit,
          Scaffold(
            appBar: GradientAppBar(
              title: 'Arjun Guruji',
              actions: [
                const LanguageButton(),
                IconButton(icon: const Icon(Icons.settings), onPressed: () {}),
                IconButton(icon: const Icon(Icons.notifications), onPressed: () {}),
              ],
            ),
            body: const HomePageContent(),
          ),
        );

    testWidgets('the tiles and search change language when the bar button is tapped', (tester) async {
      phone(tester, const Size(390, 900));
      final cubit = LanguageCubit(MemoryBox(), deviceLanguageCodes: ['en']);
      await tester.pumpWidget(home(cubit));
      await tester.pump(const Duration(seconds: 2));

      expect(find.text('Books'), findsOneWidget);
      expect(find.text('Events'), findsOneWidget);
      expect(find.text('Panchang'), findsWidgets);
      expect(find.text('ಕನ್ನಡ'), findsOneWidget); // the button names the OTHER language
      expect(find.text('English'), findsNothing);

      await tester.tap(find.text('ಕನ್ನಡ'));
      await tester.pump(const Duration(seconds: 2));

      expect(cubit.state.lang, 'kn');
      expect(find.text('Books'), findsNothing);
      expect(find.text('ಪುಸ್ತಕಗಳು'), findsOneWidget);
      expect(find.text('ಕಾರ್ಯಕ್ರಮಗಳು'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('ಕನ್ನಡ'), findsNothing);
      expect(find.text('Arjun Guruji'), findsOneWidget); // the name stays

      await tester.tap(find.text('English'));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Books'), findsOneWidget);
    });

    testWidgets('a phone set to Kannada opens in Kannada', (tester) async {
      phone(tester, const Size(390, 900));
      final cubit = LanguageCubit(MemoryBox(), deviceLanguageCodes: ['kn']);
      await tester.pumpWidget(home(cubit));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('ಪುಸ್ತಕಗಳು'), findsOneWidget);
      expect(find.text('Books'), findsNothing);
    });

    testWidgets('the top bar fits a 360 px phone in Kannada with the title on one line', (tester) async {
      phone(tester, const Size(360, 800));
      final cubit = LanguageCubit(MemoryBox(), deviceLanguageCodes: ['en']);
      await tester.pumpWidget(home(cubit));
      final oneLine = tester.getSize(find.text('Arjun Guruji')).height;
      await tester.tap(find.text('ಕನ್ನಡ'));
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
      // The name keeps its single line next to the language button, settings and bell.
      expect(tester.getSize(find.text('Arjun Guruji')).height, closeTo(oneLine, 1));
      expect(tester.getRect(find.text('English')).right, lessThanOrEqualTo(360));
    });
  });

  group('Settings', () {
    testWidgets('the labels change language, from the Language choice at the top', (tester) async {
      phone(tester, const Size(420, 2400));
      final repo = _Repo();
      final bloc = SettingsBloc(
        getSettingsUseCase: GetSettingsUseCase(repo),
        saveSettingsUseCase: SaveSettingsUseCase(repo),
      )..add(LoadSettings());
      addTearDown(bloc.close);
      final box = MemoryBox();
      final cubit = LanguageCubit(box, deviceLanguageCodes: ['en']);
      await tester.pumpWidget(languageApp(
        cubit,
        SettingsPage(permissions: PushPermissionService(gateway: FakeGateway(PushPermission.granted))),
        providers: [BlocProvider<SettingsBloc>.value(value: bloc)],
      ));
      await tester.pump();
      await tester.pump();

      expect(find.text('Language / ಭಾಷೆ'), findsOneWidget);
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Text size'), findsOneWidget);

      await tester.tap(find.text('ಕನ್ನಡ'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(box.data['language'], 'kn'); // kept for next time
      expect(find.text('Appearance'), findsNothing);
      expect(find.text('Text size'), findsNothing);
      expect(find.text('ಸೆಟ್ಟಿಂಗ್‌ಗಳು'), findsOneWidget); // the page title
      expect(find.text('Language / ಭಾಷೆ'), findsOneWidget);
    });

    testWidgets('Kannada fits a 360 px phone without overflowing', (tester) async {
      phone(tester, const Size(360, 2400));
      final repo = _Repo();
      final bloc = SettingsBloc(
        getSettingsUseCase: GetSettingsUseCase(repo),
        saveSettingsUseCase: SaveSettingsUseCase(repo),
      )..add(LoadSettings());
      addTearDown(bloc.close);
      await tester.pumpWidget(languageApp(
        LanguageCubit(MemoryBox(), deviceLanguageCodes: ['kn']),
        SettingsPage(permissions: PushPermissionService(gateway: FakeGateway(PushPermission.granted))),
        providers: [BlocProvider<SettingsBloc>.value(value: bloc)],
      ));
      await tester.pump();
      await tester.pump();
      expect(find.text('ಅಕ್ಷರದ ಗಾತ್ರ'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
