import 'dart:io';

import 'package:arjun_guruji/features/Books/data/pdf_page_store.dart';
import 'package:arjun_guruji/features/Books/domain/entity/book.dart';
import 'package:arjun_guruji/features/Books/presentation/pages/pdf_view_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// The PDF view is a native view; on this platform it is only a label, which is
// enough to read what the page asked of it.
final _platform = TargetPlatformVariant.only(TargetPlatform.fuchsia);

void main() {
  late File pdf;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    pdf = File('${Directory.systemTemp.path}/pdf_view_page_test.pdf')
      ..writeAsBytesSync([0x25, 0x50, 0x44, 0x46]);
  });

  tearDown(() {
    if (pdf.existsSync()) pdf.deleteSync();
  });

  Book book() => Book(
        title: 'Gurudaari',
        imageUrl: '',
        bookType: 'pdf',
        pdfFilePath: pdf.path,
      );

  Future<PDFView> open(WidgetTester tester) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(MaterialApp(home: PDFViewerPage(book: book())));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pump();
    return tester.widget<PDFView>(find.byType(PDFView));
  }

  testWidgets('a book never read opens on its first page', (tester) async {
    final view = await open(tester);
    expect(view.defaultPage, 0);
  }, variant: _platform);

  testWidgets('a book left on page 12 opens on page 12', (tester) async {
    await PdfPageStore().save('Gurudaari', 11);
    final view = await open(tester);
    expect(view.defaultPage, 11);
    expect(find.text('12 / -'), findsOneWidget);
  }, variant: _platform);

  testWidgets('turning pages saves the page, and only the latest',
      (tester) async {
    final view = await open(tester);
    view.onPageChanged!(4, 30);
    view.onPageChanged!(5, 30);
    await tester.pump();
    expect(find.text('6 / 30'), findsOneWidget);
    expect(await tester.runAsync(() => PdfPageStore().load('Gurudaari')), 5);
  }, variant: _platform);

  testWidgets('a first report of page 1 does not wipe the saved page',
      (tester) async {
    await PdfPageStore().save('Gurudaari', 20);
    final view = await open(tester);
    view.onPageChanged!(0, 50); // some platforms say this while they jump
    await tester.pump();
    expect(await tester.runAsync(() => PdfPageStore().load('Gurudaari')), 20);
    view.onPageChanged!(20, 50); // the jump arrives
    view.onPageChanged!(21, 50);
    await tester.pump();
    expect(await tester.runAsync(() => PdfPageStore().load('Gurudaari')), 21);
  }, variant: _platform);

  testWidgets(
      'a saved page past the end of a shorter book becomes its last page',
      (tester) async {
    await PdfPageStore().save('Gurudaari', 99);
    var view = await open(tester);
    view.onRender!(40);
    await tester.pump();
    view = tester.widget<PDFView>(find.byType(PDFView));
    expect(view.defaultPage, 39);
    // The view lands on the last page, and that is what is remembered.
    view.onPageChanged!(39, 40);
    await tester.pump();
    expect(await tester.runAsync(() => PdfPageStore().load('Gurudaari')), 39);
  }, variant: _platform);
}
