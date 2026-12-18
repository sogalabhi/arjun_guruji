import 'dart:io';

import 'package:arjun_guruji/core/reader/reader_page.dart';
import 'package:arjun_guruji/core/reader/reading_palette.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/book_links.dart';
import 'package:arjun_guruji/features/Books/domain/entity/book.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ui_fakes.dart';

Book book(String title,
        {String image = '', String type = 'html', String? html}) =>
    Book(title: title, imageUrl: image, bookType: type, htmlContent: html);

void main() {
  final html = File('test/fixtures/sample_book.html').readAsStringSync();

  test('only the Gurudaari book (html or chapters) gets the audiobook reader',
      () {
    expect(audiobookReaderFor(book('ಭಕ್ತಿ ಕುಸುಮಾಂಜಲಿ', html: html)), isNull);
    expect(audiobookReaderFor(book('ಗುರುದಾರಿ', type: 'pdf')), isNull);
    final r =
        audiobookReaderFor(book('ಗುರುದಾರಿ', html: html), openAtSection: 4)!;
    expect(r.openAtSection, 4);
    expect(r.sectionFooter, isNotNull);
    expect(r.contentsLead, isNotNull);
    final byCover = audiobookReaderFor(book('x',
        image: 'https://a/Books%2Fimages%2Fbookgurudaari.jpg', html: html));
    expect(byCover, isNotNull);
    final chapters = audiobookReaderFor(Book(
      title: 'Gurudaari',
      imageUrl: '',
      bookType: 'chapters',
      chapters: [
        {'chapterName': 'a', 'content': '<p>x</p>'},
        {'chapterName': 'b', 'content': '<p>y</p>'},
      ],
    ));
    expect(chapters?.chapters?.length, 2);
  });

  testWidgets(
      'a chapter ends with "Listen to this chapter"; the book opens at that chapter',
      (tester) async {
    final rig = UiRig();
    addTearDown(rig.dispose);
    tester.view.physicalSize = const Size(420, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(rig.app(
        audiobookReaderFor(book('ಗುರುದಾರಿ', html: html), openAtSection: 3)!));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(ReaderPage), findsOneWidget);
    expect(find.text('Listen to this chapter'), findsWidgets);
    expect(find.text('Listen to this book'), findsNothing,
        reason: 'the contents screen is closed when opening at a chapter');
  });

  testWidgets('the contents screen has the audiobook card', (tester) async {
    final rig = UiRig();
    addTearDown(rig.dispose);
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester
        .pumpWidget(rig.app(audiobookReaderFor(book('ಗುರುದಾರಿ', html: html))!));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Listen to this book'), findsOneWidget);
    expect(find.textContaining('text follows the voice'), findsOneWidget);
    expect(find.text('Start reading'), findsOneWidget);
  });

  testWidgets('no link past the last written chapter', (tester) async {
    await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: ListenToChapterLinkProbe())));
    expect(find.text('Listen to this chapter'), findsNWidgets(2));
    expect(find.byType(SizedBox), findsWidgets);
  });
}

/// Builds the footer link for chapters 1, 37 (both shown) and 38 (nothing).
class ListenToChapterLinkProbe extends StatelessWidget {
  const ListenToChapterLinkProbe({super.key});
  @override
  Widget build(BuildContext context) => Column(children: [
        for (final n in [1, 37, 38])
          ListenToChapterLink(bookChapter: n, palette: ReadingPalette.light),
      ]);
}
