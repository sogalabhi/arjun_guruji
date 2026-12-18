import 'package:arjun_guruji/features/Home/presentation/widgets/home_search_bar.dart';
import 'package:arjun_guruji/features/Search/presentation/pages/search_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Home search bar says what it searches, is large, and opens Search',
      (tester) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: HomeSearchBar())));

    expect(find.text('Search books, audio, lyrics…'), findsOneWidget);
    expect(find.byIcon(Icons.search_rounded), findsOneWidget);
    expect(tester.getSize(find.byType(InkWell)).height, greaterThanOrEqualTo(48));
    final text = tester.widget<Text>(find.text('Search books, audio, lyrics…'));
    expect(text.style!.fontSize, greaterThanOrEqualTo(16));

    await tester.tap(find.byType(InkWell));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(SearchPage), findsOneWidget);
  });
}
