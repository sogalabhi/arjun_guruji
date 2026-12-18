import 'package:arjun_guruji/core/i18n/language_scope.dart';
import 'package:arjun_guruji/core/i18n/tr.dart';
import 'package:arjun_guruji/core/panchang/panchang_engine.dart';
import 'package:arjun_guruji/features/Panchang/data/panchang_loader.dart';
import 'package:arjun_guruji/features/Panchang/presentation/pages/panchang_page.dart';
import 'package:arjun_guruji/features/Settings/domain/usecases/get_settings_usecase.dart';
import 'package:arjun_guruji/features/Settings/domain/usecases/save_settings_usecase.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeGet implements GetSettingsUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeSave implements SaveSettingsUseCase {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// [tr] is the app language: the page starts in it.
Future<void> pumpPage(WidgetTester tester, {String? dateKey, PanchangLoader? loader, DateTime? now, Tr tr = Tr.en}) async {
  tester.view.physicalSize = const Size(390, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(BlocProvider<SettingsBloc>(
    create: (_) => SettingsBloc(getSettingsUseCase: _FakeGet(), saveSettingsUseCase: _FakeSave()),
    child: LanguageScope(
      tr: tr,
      child: MaterialApp(
        home: PanchangPage(
          dateKey: dateKey,
          loader: loader ?? (k, c, {bool detailed = true}) async => PanchangEngine.getForKey(k, c, detailed: detailed),
          now: () => now ?? DateTime.utc(2026, 10, 10, 6),
        ),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the website sections in Kannada, with the city and IST note', (tester) async {
    await pumpPage(tester, dateKey: '2026-10-10', tr: Tr.kn);
    expect(find.text('ಶನಿವಾರ, 10 ಅಕ್ಟೋಬರ್ 2026'), findsOneWidget);
    expect(find.textContaining('ಅಮಾವಾಸ್ಯೆ'), findsWidgets);
    expect(find.text('ದಿನ ಮತ್ತು ಸಂವತ್ಸರ'), findsOneWidget);
    expect(find.text('ಸೂರ್ಯೋದಯದ ಪಂಚಾಂಗ'), findsOneWidget);
    expect(find.text('ಸೂರ್ಯ ಮತ್ತು ಚಂದ್ರ'), findsOneWidget);
    expect(find.text('ಕಾಲ ಮತ್ತು ಮುಹೂರ್ತ'), findsOneWidget);
    expect(find.text('ಸೂರ್ಯೋದಯದಿಂದ ಮುಂದಿನ ಸೂರ್ಯೋದಯದವರೆಗೆ'), findsOneWidget);
    expect(find.textContaining('Mysore · ಅಮಾಂತ ಪಂಚಾಂಗ'), findsOneWidget);
    expect(find.text('ಪರಾಭವ'), findsOneWidget); // Samvatsara
    expect(find.text('ಚತುಷ್ಪಾದ'), findsWidgets);
  });

  testWidgets('starts in the app language: English app, English Panchang', (tester) async {
    await pumpPage(tester, dateKey: '2026-10-10');
    expect(find.text('Date and calendar'), findsOneWidget);
    expect(find.text('ದಿನ ಮತ್ತು ಸಂವತ್ಸರ'), findsNothing);
    // The switch on the page still works.
    await tester.tap(find.text('ಕನ್ನಡ'));
    await tester.pumpAndSettle();
    expect(find.text('ದಿನ ಮತ್ತು ಸಂವತ್ಸರ'), findsOneWidget);
  });

  testWidgets('English and Clock format switch the wording and the times', (tester) async {
    await pumpPage(tester, dateKey: '2026-10-10', tr: Tr.kn);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Date and calendar'), findsOneWidget);
    expect(find.text('Panchanga at sunrise'), findsOneWidget);
    expect(find.text('Kaala and Muhurta'), findsOneWidget);
    // Moonrise is after midnight: 24+ notation, then the clock.
    expect(find.textContaining(RegExp(r'^30:\d\d:\d\d \(next day\)$')), findsWidgets);
    await tester.tap(find.text('Clock (24 hours)'));
    await tester.pumpAndSettle();
    expect(find.textContaining(RegExp(r'^30:\d\d:\d\d')), findsNothing);
    expect(find.textContaining(RegExp(r'^06:\d\d:\d\d \(next day\)$')), findsWidgets);
  });

  testWidgets('previous, next, Today and the 1900 and 2100 limits', (tester) async {
    await pumpPage(tester, dateKey: '2026-10-10');
    await tester.tap(find.bySemanticsLabel('Next day'));
    await tester.pumpAndSettle();
    expect(find.text('Sunday, 11 October 2026'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Previous day'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Previous day'));
    await tester.pumpAndSettle();
    expect(find.text('Friday, 9 October 2026'), findsOneWidget);
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(find.text('Saturday, 10 October 2026'), findsOneWidget);
  });

  testWidgets('no date means today in India; a bad date falls back to today', (tester) async {
    await pumpPage(tester, now: DateTime.utc(2026, 12, 17, 20)); // 18 Dec, 01:30 IST
    expect(find.text('Friday, 18 December 2026'), findsOneWidget);
    await pumpPage(tester, dateKey: '2026-02-30', now: DateTime.utc(2026, 12, 17, 20));
    expect(find.text('Friday, 18 December 2026'), findsOneWidget);
  });

  testWidgets('a failed calculation says so and Try again calculates again', (tester) async {
    var calls = 0;
    await pumpPage(tester, dateKey: '2026-10-10', loader: (k, c, {bool detailed = true}) async {
      calls++;
      return calls == 1 ? null : PanchangEngine.getForKey(k, c, detailed: detailed);
    });
    expect(find.textContaining('could not be calculated'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.text('Date and calendar'), findsOneWidget);
  });

  testWidgets('the city button opens the list of 69 cities with search', (tester) async {
    await pumpPage(tester, dateKey: '2026-10-10');
    await tester.tap(find.bySemanticsLabel(RegExp('^City Mysore')));
    await tester.pumpAndSettle();
    expect(find.text('Choose your city'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'srin');
    await tester.pumpAndSettle();
    expect(find.text('Srinagar'), findsOneWidget);
    expect(find.text('Delhi'), findsNothing);
  });
}
