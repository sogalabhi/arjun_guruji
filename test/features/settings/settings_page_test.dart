import 'package:arjun_guruji/core/notifications/push_permission.dart';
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

import '../../core/push_permission_test.dart' show FakeGateway;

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
}
