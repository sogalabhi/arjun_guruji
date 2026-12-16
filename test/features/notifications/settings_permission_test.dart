import 'package:arjun_guruji/core/notifications/push_permission.dart';
import 'package:arjun_guruji/features/Gallery/presentation/pages/full_page_viewer_page.dart';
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
import 'package:photo_view/photo_view_gallery.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/push_permission_test.dart' show FakeGateway;

class _Repo implements SettingsRepository {
  SettingsEntity settings;
  _Repo(this.settings);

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

  Future<(_Repo, FakeGateway)> pumpSettings(
    WidgetTester tester, {
    required bool enabled,
    required PushPermission os,
    PushPermission? afterRequest,
    bool askedBefore = false,
  }) async {
    tester.view.physicalSize = const Size(420, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'push_prompt_os_asked': askedBefore});

    final repo = _Repo(SettingsEntity.initial().copyWith(enableNotifications: enabled));
    final gateway = FakeGateway(os, onRequest: afterRequest);
    final service = PushPermissionService(gateway: gateway);
    final bloc = SettingsBloc(
      getSettingsUseCase: GetSettingsUseCase(repo),
      saveSettingsUseCase: SaveSettingsUseCase(repo),
    )..add(LoadSettings());
    addTearDown(bloc.close);
    await tester.pumpWidget(BlocProvider.value(
      value: bloc,
      child: MaterialApp(home: SettingsPage(permissions: service)),
    ));
    await tester.pump();
    await tester.pump();
    return (repo, gateway);
  }

  Switch notificationSwitch(WidgetTester tester) => tester.widget<Switch>(
      find.descendant(of: find.widgetWithText(SwitchListTile, 'Push Notifications'), matching: find.byType(Switch)));

  testWidgets('allowed and enabled: the switch is on', (tester) async {
    await pumpSettings(tester, enabled: true, os: PushPermission.granted);
    expect(notificationSwitch(tester).value, isTrue);
    expect(find.text('Open phone settings'), findsNothing);
  });

  testWidgets('blocked by the phone: the switch shows off and says why', (tester) async {
    final (_, gateway) = await pumpSettings(tester, enabled: true, os: PushPermission.denied);
    expect(notificationSwitch(tester).value, isFalse);
    expect(find.text('Blocked in your phone settings'), findsOneWidget);
    await tester.tap(find.text('Open phone settings'));
    expect(gateway.settingsOpened, 1);
  });

  testWidgets('turning on asks the phone, and turns on when allowed', (tester) async {
    final (repo, gateway) = await pumpSettings(
      tester,
      enabled: false,
      os: PushPermission.denied,
      afterRequest: PushPermission.granted,
    );
    await tester.tap(find.byType(Switch).first);
    await tester.pump();
    await tester.pump();
    expect(gateway.requests, 1);
    expect(repo.settings.enableNotifications, isTrue);
    expect(notificationSwitch(tester).value, isTrue);
  });

  testWidgets('turning on when the phone refuses stays off and offers phone settings', (tester) async {
    final (repo, gateway) = await pumpSettings(
      tester,
      enabled: false,
      os: PushPermission.denied,
      afterRequest: PushPermission.denied,
    );
    await tester.tap(find.byType(Switch).first);
    await tester.pump();
    await tester.pump();
    expect(gateway.requests, 1);
    expect(repo.settings.enableNotifications, isFalse);
    expect(notificationSwitch(tester).value, isFalse);
    expect(find.text('Notifications are blocked for this app on your phone.'), findsOneWidget);
    expect(find.text('Open settings'), findsOneWidget);
  });

  testWidgets('if the phone will not ask again, no request is made', (tester) async {
    final (repo, gateway) = await pumpSettings(
      tester,
      enabled: false,
      os: PushPermission.denied,
      askedBefore: true,
    );
    await tester.tap(find.byType(Switch).first);
    await tester.pump();
    await tester.pump();
    expect(gateway.requests, 0);
    expect(repo.settings.enableNotifications, isFalse);
    expect(find.text('Notifications are blocked for this app on your phone.'), findsOneWidget);
  });

  testWidgets('turning off needs no permission and is saved', (tester) async {
    final (repo, gateway) = await pumpSettings(tester, enabled: true, os: PushPermission.granted);
    await tester.tap(find.byType(Switch).first);
    await tester.pump();
    await tester.pump();
    expect(gateway.requests, 0);
    expect(repo.settings.enableNotifications, isFalse);
  });

  testWidgets('the photo viewer stays on the photo it was opened on', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: FullScreenImageViewer(
        imageUrls: ['https://example.com/1.jpg', 'https://example.com/2.jpg', 'https://example.com/3.jpg'],
        initialIndex: 2,
      ),
    ));
    final gallery = find.byType(PhotoViewGallery);
    PageController controller() => tester.widget<PhotoViewGallery>(gallery).pageController!;
    final first = controller();
    expect(first.initialPage, 2);

    // Tapping hides the controls: a rebuild must keep the same controller.
    await tester.tap(gallery);
    await tester.pump();
    expect(find.byIcon(Icons.close), findsNothing);
    expect(identical(controller(), first), isTrue);
    expect(controller().page, 2);
  });
}
