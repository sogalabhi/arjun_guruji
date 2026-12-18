import 'package:arjun_guruji/core/reader/reader_page.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_bloc.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_event.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'reader_page_test.dart' show FakeBox, book, makeBloc;

/// The largest reading size the app offers, on a small phone whose own text
/// size is also at the maximum: nothing may overflow.
const _largest = 32.0;

const _lyric = 'ಶ್ರೀ ಗುರುಭ್ಯೋ ನಮಃ\n'
    'ಓಂ ಜಯ ಜಯ ಅರ್ಜುನ ಗುರುದೇವ ಜಯ ಜಯ ಅವಧೂತ ಗುರುದೇವ\n'
    'A very long line of English text that has to wrap onto several lines on a narrow phone screen';

void main() {
  Future<SettingsBloc> open(
    WidgetTester tester, {
    required String content,
    String kind = 'lyrics',
    double size = _largest,
    double textScale = 2.0,
  }) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final bloc = makeBloc(FakeBox());
    addTearDown(bloc.close);
    bloc.add(UpdateFontSize(size));
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: BlocProvider.value(
        value: bloc,
        child: ReaderPage(kind: kind, title: 'ಶ್ರೀ ಗುರುಭ್ಯೋ ನಮಃ', content: content, positionBox: FakeBox()),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 600));
    return bloc;
  }

  testWidgets('a lyric at the largest text size does not overflow', (tester) async {
    final bloc = await open(tester, content: _lyric);
    expect(bloc.state.settings.fontSize, _largest);
    expect(find.textContaining('ಜಯ ಜಯ ಅರ್ಜುನ'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a book at the largest text size does not overflow, contents or text',
      (tester) async {
    await open(tester, content: book, kind: 'book');
    expect(find.text('Start reading'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Start reading'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the reading text really grows with the saved size', (tester) async {
    await open(tester, content: _lyric, size: 16, textScale: 1);
    final small = tester.getSize(find.textContaining('ಜಯ ಜಯ ಅರ್ಜುನ', findRichText: true).first).height;
    await tester.pumpWidget(const SizedBox());
    await open(tester, content: _lyric, size: _largest, textScale: 1);
    final large = tester.getSize(find.textContaining('ಜಯ ಜಯ ಅರ್ಜುನ', findRichText: true).first).height;
    expect(large, greaterThan(small));
  });
}
