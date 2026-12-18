import 'package:arjun_guruji/core/notifications/push_permission.dart';
import 'package:arjun_guruji/features/Settings/data/datasource/settings_local_ds.dart';
import 'package:arjun_guruji/features/Settings/data/repository/settings_repository_impl.dart';
import 'package:arjun_guruji/features/Settings/domain/entity/settings_entity.dart';
import 'package:arjun_guruji/features/Settings/domain/repository/settings_repository.dart';
import 'package:arjun_guruji/features/Settings/domain/usecases/get_settings_usecase.dart';
import 'package:arjun_guruji/features/Settings/domain/usecases/save_settings_usecase.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_bloc.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_event.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_state.dart';
import 'package:arjun_guruji/features/Settings/presentation/pages/settings_page.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/push_permission_test.dart' show FakeGateway;
import '../../core/reader/reader_page_test.dart' show FakeBox;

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

  Future<SettingsBloc> pump(
    WidgetTester tester, {
    Future<bool> Function(Uri url)? openUrl,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = const Size(420, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = _Repo();
    final bloc = SettingsBloc(
      getSettingsUseCase: GetSettingsUseCase(repo),
      saveSettingsUseCase: SaveSettingsUseCase(repo),
    )..add(LoadSettings());
    addTearDown(bloc.close);
    await tester.pumpWidget(BlocProvider.value(
      value: bloc,
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: SettingsPage(
          permissions: PushPermissionService(gateway: FakeGateway(PushPermission.granted)),
          openUrl: openUrl,
        ),
      ),
    ));
    await tester.pump();
    await tester.pump();
    return bloc;
  }

  group('Privacy Policy', () {
    testWidgets('is listed under About and opens the website privacy page', (tester) async {
      final opened = <Uri>[];
      await pump(tester, openUrl: (url) async {
        opened.add(url);
        return true;
      });
      expect(find.text('Privacy Policy'), findsOneWidget);
      await tester.tap(find.text('Privacy Policy'));
      await tester.pump();
      expect(opened.map((u) => u.toString()), ['https://arjunguruji.vercel.app/privacy']);
      expect(find.text('Could not open the privacy policy.'), findsNothing);
    });

    testWidgets('says so when the page cannot be opened', (tester) async {
      await pump(tester, openUrl: (_) async => false);
      await tester.tap(find.text('Privacy Policy'));
      await tester.pump();
      expect(find.text('Could not open the privacy policy.'), findsOneWidget);
    });

    testWidgets('says so when opening throws', (tester) async {
      await pump(tester, openUrl: (_) async => throw Exception('no browser'));
      await tester.tap(find.text('Privacy Policy'));
      await tester.pump();
      expect(find.text('Could not open the privacy policy.'), findsOneWidget);
    });
  });

  group('Text size', () {
    testWidgets('the slider sets the reading size and the preview follows it', (tester) async {
      final bloc = await pump(tester);
      Text preview() => tester.widget<Text>(find.textContaining('Live preview of reading text.'));
      expect(preview().style?.fontSize, 20);

      final slider = find.byType(Slider);
      await tester.ensureVisible(slider);
      // The right end of the slider is the largest size.
      final box = tester.getRect(slider);
      await tester.tapAt(Offset(box.right - 1, box.center.dy));
      await tester.pump();
      await tester.pump();
      expect(bloc.state.settings.fontSize, 32);
      expect(preview().style?.fontSize, 32);
    });

    testWidgets('the largest size on a small phone with huge system text does not overflow',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      final bloc = await pump(tester, textScale: 2);
      tester.view.physicalSize = const Size(320, 640);
      bloc.add(const UpdateFontSize(32));
      await tester.pump();
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView), const Offset(0, -4000));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    test('the chosen size is kept for next time', () async {
      final box = FakeBox();
      SettingsBloc make() {
        final repo = SettingsRepositoryImpl(SettingsLocalDataSourceImpl(box));
        return SettingsBloc(
          getSettingsUseCase: GetSettingsUseCase(repo),
          saveSettingsUseCase: SaveSettingsUseCase(repo),
        );
      }

      final first = make();
      first.add(const UpdateFontSize(28));
      await first.stream.firstWhere((s) => s.settings.fontSize == 28);
      await first.close();

      final second = make()..add(LoadSettings());
      final loaded = await second.stream.firstWhere((s) => s is SettingsLoaded);
      expect(loaded.settings.fontSize, 28);
      await second.close();
    });
  });
}
