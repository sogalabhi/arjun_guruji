import 'package:arjun_guruji/features/Gallery/domain/gallery_photo.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Where the list came from.
enum GallerySource {
  /// Fetched just now.
  network,

  /// The last list that loaded; the phone is offline or the site is down.
  saved,

  /// The photos inside the app; nothing was ever fetched on this phone.
  bundled,
}

class GalleryResult {
  final List<GalleryPhoto> photos;
  final GallerySource source;
  const GalleryResult(this.photos, this.source);

  /// True when the list may be older than the website's.
  bool get isStale => source != GallerySource.network;
}

/// Gets the text of [url]. Throws when it cannot.
typedef TextFetcher = Future<String> Function(Uri url);

Future<String> fetchTextWithDio(Uri url) async {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 12),
      responseType: ResponseType.plain,
      // Always ask the server: the point is to see photos added today.
      headers: const {'Cache-Control': 'no-cache'},
    ),
  );
  final response = await dio.getUri<String>(url);
  final body = response.data;
  if (body == null || body.isEmpty) {
    throw const FormatException('Empty gallery list');
  }
  return body;
}

/// Loads the photo list from the website, remembers the last good one, and
/// falls back to it (then to the bundled photos) when the fetch fails.
class GalleryRepository {
  static const cacheKey = 'gallery_list_v1';

  final TextFetcher _fetch;
  final Future<SharedPreferences> Function() _prefs;
  final List<GalleryPhoto> _bundled;

  GalleryRepository({
    TextFetcher? fetch,
    Future<SharedPreferences> Function()? prefs,
    List<GalleryPhoto> bundled = bundledGalleryPhotos,
  })  : _fetch = fetch ?? fetchTextWithDio,
        _prefs = prefs ?? SharedPreferences.getInstance,
        _bundled = bundled;

  Future<GalleryResult> load() async {
    try {
      final text = await _fetch(galleryListUrl);
      final photos = parseGalleryJson(text);
      if (photos.isEmpty) {
        throw const FormatException('The gallery list is empty');
      }
      await _save(text);
      return GalleryResult(photos, GallerySource.network);
    } catch (_) {
      // Offline, a server error, or a list that is broken: use what we have.
    }
    final saved = await _saved();
    if (saved != null) return GalleryResult(saved, GallerySource.saved);
    return GalleryResult(_bundled, GallerySource.bundled);
  }

  Future<void> _save(String text) async {
    try {
      await (await _prefs()).setString(cacheKey, text);
    } catch (_) {}
  }

  Future<List<GalleryPhoto>?> _saved() async {
    try {
      final text = (await _prefs()).getString(cacheKey);
      if (text == null) return null;
      final photos = parseGalleryJson(text);
      return photos.isEmpty ? null : photos;
    } catch (_) {
      return null;
    }
  }
}
