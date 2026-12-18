import 'package:shared_preferences/shared_preferences.dart';

/// Remembers the page a PDF book was left on, so it reopens there (the
/// website's PdfReader does the same with `book-pdf-page:<id>`).
///
/// Pages are 0-based, as the PDF view counts them. Books are told apart by
/// title, like the reader's saved places.
class PdfPageStore {
  final Future<SharedPreferences> Function() _prefs;

  PdfPageStore({Future<SharedPreferences> Function()? prefs})
      : _prefs = prefs ?? SharedPreferences.getInstance;

  static String keyFor(String title) => 'book-pdf-page:$title';

  /// The saved page, or 0 (the first page) when there is none or it cannot be
  /// read. Never throws: resuming is a convenience.
  Future<int> load(String title) async {
    try {
      final page = (await _prefs()).getInt(keyFor(title));
      return page == null || page < 0 ? 0 : page;
    } catch (_) {
      return 0;
    }
  }

  Future<void> save(String title, int page) async {
    if (page < 0) return;
    try {
      await (await _prefs()).setInt(keyFor(title), page);
    } catch (_) {
      // Resume is a convenience; never let it break reading.
    }
  }
}
