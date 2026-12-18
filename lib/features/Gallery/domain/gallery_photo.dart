import 'dart:convert';

/// The website that publishes the photo list (`/gallery.json`).
final Uri gallerySite = Uri.parse('https://arjunguruji.vercel.app/');
final Uri galleryListUrl = gallerySite.resolve('/gallery.json');

/// One photo. For a bundled photo [full] and [thumb] are asset paths
/// (`assets/img1.jpeg`); otherwise they are absolute web addresses.
class GalleryPhoto {
  final String full;
  final String thumb;
  final int width;
  final int height;
  final String caption;

  const GalleryPhoto({
    required this.full,
    required this.thumb,
    this.width = 0,
    this.height = 0,
    this.caption = '',
  });

  bool get isAsset => full.startsWith('assets/');

  /// Width over height, or null when the size is not known.
  double? get aspectRatio => width > 0 && height > 0 ? width / height : null;

  @override
  bool operator ==(Object other) =>
      other is GalleryPhoto &&
      other.full == full &&
      other.thumb == thumb &&
      other.width == width &&
      other.height == height &&
      other.caption == caption;

  @override
  int get hashCode => Object.hash(full, thumb, width, height, caption);
}

/// The photos that ship inside the app. Shown when the list cannot be fetched
/// and nothing was saved before.
const List<GalleryPhoto> bundledGalleryPhotos = [
  GalleryPhoto(
    full: 'assets/img1.jpeg',
    thumb: 'assets/img1.jpeg',
    width: 265,
    height: 604,
  ),
  GalleryPhoto(
    full: 'assets/img2.jpg',
    thumb: 'assets/img2.jpg',
    width: 772,
    height: 627,
  ),
  GalleryPhoto(
    full: 'assets/img3.jpg',
    thumb: 'assets/img3.jpg',
    width: 853,
    height: 1280,
  ),
  GalleryPhoto(
    full: 'assets/img4.jpeg',
    thumb: 'assets/img4.jpeg',
    width: 625,
    height: 471,
  ),
  GalleryPhoto(
    full: 'assets/img5.jpeg',
    thumb: 'assets/img5.jpeg',
    width: 590,
    height: 1280,
  ),
  GalleryPhoto(
    full: 'assets/img6.jpeg',
    thumb: 'assets/img6.jpeg',
    width: 1084,
    height: 1280,
  ),
  GalleryPhoto(
    full: 'assets/img7.jpeg',
    thumb: 'assets/img7.jpeg',
    width: 530,
    height: 915,
  ),
  GalleryPhoto(
    full: 'assets/img9.jpeg',
    thumb: 'assets/img9.jpeg',
    width: 851,
    height: 737,
  ),
  GalleryPhoto(
    full: 'assets/img10.png',
    thumb: 'assets/img10.png',
    width: 349,
    height: 340,
  ),
  GalleryPhoto(
    full: 'assets/img12.jpg',
    thumb: 'assets/img12.jpg',
    width: 1240,
    height: 877,
  ),
];

int _size(Object? v) {
  if (v is num && v.isFinite && v > 0) return v.round();
  return 0;
}

String _text(Object? v) => v is String ? v.trim() : '';

/// Reads the website's `gallery.json` text into photos. Addresses starting
/// with `/` (or any relative path) are resolved against [base]. Entries
/// without a usable `full` address are skipped; a missing `thumb` falls back
/// to the full photo. Throws [FormatException] when the document is not
/// `{ "photos": [ ... ] }`.
List<GalleryPhoto> parseGalleryJson(String source, {Uri? base}) {
  final Object? json;
  try {
    json = jsonDecode(source);
  } on FormatException {
    throw const FormatException('The gallery list is not valid JSON');
  }
  if (json is! Map || json['photos'] is! List) {
    throw const FormatException(
      'The gallery list is not in the expected format',
    );
  }
  final site = base ?? gallerySite;
  String? resolve(String path) {
    if (path.isEmpty) return null;
    try {
      final uri = site.resolve(path);
      return uri.hasScheme &&
              (uri.scheme == 'http' || uri.scheme == 'https') &&
              uri.host.isNotEmpty
          ? uri.toString()
          : null;
    } on FormatException {
      return null;
    }
  }

  final photos = <GalleryPhoto>[];
  for (final entry in json['photos'] as List) {
    if (entry is! Map) continue;
    final full = resolve(_text(entry['full']));
    if (full == null) continue;
    photos.add(
      GalleryPhoto(
        full: full,
        thumb: resolve(_text(entry['thumb'])) ?? full,
        width: _size(entry['width']),
        height: _size(entry['height']),
        caption: _text(entry['caption']),
      ),
    );
  }
  return photos;
}
