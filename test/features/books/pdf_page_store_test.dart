import 'package:arjun_guruji/features/Books/data/pdf_page_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a book never opened starts on the first page', () async {
    expect(await PdfPageStore().load('Gurudaari'), 0);
  });

  test('the page a book was left on comes back', () async {
    final store = PdfPageStore();
    await store.save('Gurudaari', 41);
    expect(await store.load('Gurudaari'), 41);
    // A new store, as after the app restarts.
    expect(await PdfPageStore().load('Gurudaari'), 41);
  });

  test('each book keeps its own page', () async {
    final store = PdfPageStore();
    await store.save('One', 3);
    await store.save('Two', 9);
    expect(await store.load('One'), 3);
    expect(await store.load('Two'), 9);
  });

  test('a later page replaces an earlier one', () async {
    final store = PdfPageStore();
    await store.save('One', 3);
    await store.save('One', 0);
    expect(await store.load('One'), 0);
  });

  test('a bad saved value opens on the first page', () async {
    SharedPreferences.setMockInitialValues({PdfPageStore.keyFor('One'): -5});
    expect(await PdfPageStore().load('One'), 0);
    SharedPreferences.setMockInitialValues({PdfPageStore.keyFor('One'): 'abc'});
    expect(await PdfPageStore().load('One'), 0);
  });

  test('uses the same key shape as the website', () {
    expect(PdfPageStore.keyFor('x'), 'book-pdf-page:x');
  });

  test('storage that fails never throws', () async {
    final store = PdfPageStore(prefs: () async => throw StateError('no disk'));
    expect(await store.load('One'), 0);
    await store.save('One', 4);
  });
}
